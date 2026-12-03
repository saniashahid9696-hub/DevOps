#!/usr/bin/env bash
set -euo pipefail

# Run Django migrations once as an ECS Fargate task (not in every web replica).
# Usage: ./scripts/run-ecs-migrations.sh staging|production
ENVIRONMENT="${1:?Usage: $0 staging|production}"
case "$ENVIRONMENT" in
  staging|production) ;;
  *) echo "Environment must be staging or production" >&2; exit 2 ;;
esac

REGION="us-west-2"
CLUSTER="$(terraform -chdir=infra output -raw ecs_cluster_name)"
TASK_DEFINITION="$(terraform -chdir=infra output -raw orders_api_task_definition_arn)"
SUBNETS="$(terraform -chdir=infra output -json private_subnet_ids | jq -r 'join(",")')"
SECURITY_GROUP="$(terraform -chdir=infra output -raw orders_api_security_group_id)"

TASK_ARN="$(aws ecs run-task \
  --region "$REGION" \
  --cluster "$CLUSTER" \
  --launch-type FARGATE \
  --task-definition "$TASK_DEFINITION" \
  --network-configuration "awsvpcConfiguration={subnets=[$SUBNETS],securityGroups=[$SECURITY_GROUP],assignPublicIp=DISABLED}" \
  --overrides '{"containerOverrides":[{"name":"orders-api","command":["python","manage.py","migrate","--noinput"]}]}' \
  --query 'tasks[0].taskArn' --output text)"

if [[ -z "$TASK_ARN" || "$TASK_ARN" == "None" ]]; then
  echo "ECS migration task could not be started" >&2
  exit 1
fi

aws ecs wait tasks-stopped --region "$REGION" --cluster "$CLUSTER" --tasks "$TASK_ARN"
EXIT_CODE="$(aws ecs describe-tasks --region "$REGION" --cluster "$CLUSTER" --tasks "$TASK_ARN" --query "tasks[0].containers[?name=='orders-api'].exitCode | [0]" --output text)"
if [[ "$EXIT_CODE" != "0" ]]; then
  echo "Migration task failed (exit code: $EXIT_CODE). Inspect its CloudWatch logs." >&2
  aws ecs describe-tasks --region "$REGION" --cluster "$CLUSTER" --tasks "$TASK_ARN" --query 'tasks[0].containers[*].[name,reason,exitCode]' --output table
  exit 1
fi

echo "Django migrations completed successfully for $ENVIRONMENT."
