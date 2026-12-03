# Operations Runbook

Region: `us-west-2` (Oregon). Run commands from a terminal with AWS CLI credentials/role access for the target environment. Replace placeholders such as `<cluster>`; do not paste passwords or secret values into commands or tickets.

## 1. Failed application deployment

### 1.1 Identify the failure

```bash
aws ecs describe-services --region us-west-2 --cluster <cluster> --services <service>
aws ecs list-tasks --region us-west-2 --cluster <cluster> --service-name <service>
aws elbv2 describe-target-health --region us-west-2 --target-group-arn <target-group-arn>
```

Look at `events`, `rolloutState`, `rolloutStateReason`, task `lastStatus`/`stopCode`, and target health `Reason`/`Description`. Common causes include bad image URI, image pull permission, secret access denied, wrong port, health endpoint failure, insufficient CPU/memory, or database connectivity.

### 1.2 Inspect logs and metrics

```bash
aws logs tail /ecs/devops-assignment-staging/orders-api --since 30m --follow --region us-west-2
aws logs tail /ecs/devops-assignment-staging/notify-svc --since 30m --follow --region us-west-2
aws cloudwatch describe-alarms --region us-west-2 --state-value ALARM
```

For production replace `staging` with `production`. Do not print secret values while troubleshooting. Check CloudWatch CPU, ALB 5xx, and unhealthy target alarms. Check ECS service events for failed health checks and stopped-task reasons.

### 1.3 Identify the previous working version

```bash
aws ecs describe-services --region us-west-2 --cluster <cluster> --services <service> --query 'services[0].deployments[*].[status,taskDefinition,rolloutState]' --output table
aws ecs list-task-definitions --region us-west-2 --family-prefix <task-family> --sort DESC
```

The previous completed deployment's task definition ARN is the rollback target. The image tags are full Git commit SHAs; do not rebuild the old image.

### 1.4 Roll back manually

```bash
aws ecs update-service --region us-west-2 --cluster <cluster> --service <service> --task-definition <previous-task-definition-arn>
aws ecs wait services-stable --region us-west-2 --cluster <cluster> --services <service>
```

Repeat for the other service only if it also needs rollback. The Terraform ECS services have deployment circuit breakers with rollback enabled; AWS automatically returns a failed deployment to the last completed deployment when the circuit breaker detects failure.

### 1.5 Verify recovery

```bash
aws ecs describe-services --region us-west-2 --cluster <cluster> --services <service> --query 'services[0].deployments'
curl --fail https://<your-hostname>/health
curl --fail https://<your-hostname>/orders
curl --fail https://<your-hostname>/notify
```

Check target health, service stability, application logs, and the relevant CloudWatch alarms. Record the failed commit SHA, previous task definition, root cause, and recovery time.

## 2. Database failure or data loss

### 2.1 Identify database-related issues

Check `/orders` response, Orders API logs, ECS stopped-task details, RDS instance status, free storage, CPU, and connection metrics:

```bash
aws rds describe-db-instances --region us-west-2 --db-instance-identifier <db-instance-id>
aws cloudwatch get-metric-statistics --region us-west-2 \
  --namespace AWS/RDS --metric-name DatabaseConnections \
  --dimensions Name=DBInstanceIdentifier,Value=<db-instance-id> \
  --start-time <UTC-start-time> --end-time <UTC-end-time> \
  --period 300 --statistics Average Maximum
aws logs tail /ecs/devops-assignment-production/orders-api --since 1h --region us-west-2
```

Do not delete the failed database while investigating. Capture its identifier, latest restorable time, and incident timeline.

### 2.2 Find the point-in-time restore window

```bash
aws rds describe-db-instances --region us-west-2 \
  --db-instance-identifier <db-instance-id> \
  --query 'DBInstances[0].[LatestRestorableTime,BackupRetentionPeriod]' --output table
```

Automated backups are configured for 7 days in staging and 35 days in production. PITR is available only within the configured retention window and AWS's available restore time range.

### 2.3 Restore to a new RDS instance

Choose a restore timestamp immediately before the data-loss event (UTC). Restore creates a **new DB instance**, not an overwrite:

```bash
aws rds restore-db-instance-to-point-in-time --region us-west-2 \
  --source-db-instance-identifier <source-db-instance-id> \
  --target-db-instance-identifier <new-db-instance-id> \
  --restore-time 2026-12-02T18:25:00Z \
  --db-subnet-group-name <existing-private-db-subnet-group> \
  --vpc-security-group-ids <orders-api-only-rds-security-group-id> \
  --no-publicly-accessible

aws rds wait db-instance-available --region us-west-2 --db-instance-identifier <new-db-instance-id>
aws rds describe-db-instances --region us-west-2 --db-instance-identifier <new-db-instance-id>
```

Verify that the restored instance remains private, encrypted, and attached to the correct DB subnet group/security group. Do not open port 3306 to the internet.

### 2.4 Update application connectivity

Retrieve only the secret metadata/ARN, not the password value, and update the secret's host/endpoint field if using a JSON connection secret. In this implementation the RDS-managed secret stores credentials and the DB host is supplied separately as `DB_HOST` in the task definition. Update the Terraform database endpoint reference by importing/adjusting the recovered DB resource through a reviewed change, or update the task definition's `DB_HOST` to the new RDS endpoint in a controlled emergency change. Never put the new password in a shell argument, Terraform variable, or Git file.

After updating the task definition/configuration:

```bash
aws ecs update-service --region us-west-2 --cluster <cluster> --service <orders-api-service> --force-new-deployment
aws ecs wait services-stable --region us-west-2 --cluster <cluster> --services <orders-api-service>
```

If credentials were rotated during recovery, update the Secrets Manager secret and ensure the task execution role still has permission. Force a new deployment because ECS injects secrets when a task starts; running tasks do not automatically refresh environment variables.

### 2.5 Verify integrity and functionality

```bash
curl --fail https://<your-hostname>/health
curl --fail https://<your-hostname>/orders
```

Compare expected sample/production row counts and business checks with the application owner. Verify RDS status, ECS service stability, CloudWatch errors, and target health. Keep the old DB instance until the owner approves deletion and the recovery is accepted.

## 3. Recovery objectives and assumptions

- **RPO:** point-in-time restore to a recent time inside the automated backup window; actual loss is bounded by the last restorable point, not a guaranteed zero-loss promise.
- **RTO:** no hard guarantee. Budget tens of minutes to hours for restore provisioning, secret/endpoint changes, task restart, and validation. Measure in a rehearsal.
- Restored RDS receives a new endpoint. The application must reconnect using the updated `DB_HOST`; existing Django processes need a task restart.
- Database schema changes must use expand/contract migration patterns so the previous application image remains compatible during rollback.

## 4. Useful quick checks

```bash
aws ecs list-services --region us-west-2 --cluster <cluster>
aws ecs describe-services --region us-west-2 --cluster <cluster> --services <service>
aws elbv2 describe-target-health --region us-west-2 --target-group-arn <target-group-arn>
aws logs tail <log-group-name> --region us-west-2 --since 15m
aws cloudwatch describe-alarms --region us-west-2 --state-value ALARM
```
