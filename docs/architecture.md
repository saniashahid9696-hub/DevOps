# Architecture and Operational Notes

```mermaid
flowchart LR
  Client --> ALB[Public ALB :443]
  ALB -->|/orders| O[ECS Orders API]
  ALB -->|/notify| N[ECS Notify]
  O --> DB[(Private RDS MySQL)]
  O --> SM[Secrets Manager]
  O --> CW[CloudWatch Logs / Alarms]
  N --> CW
  ALB --> CW
  CW --> SNS[SNS email]
  GH[GitHub Actions OIDC] --> ECR[Private ECR]
  ECR --> O
  ECR --> N
```

## Network trust boundaries

- ALB security group accepts 80/443 from the internet.
- Orders and Notify security groups accept only their respective application port from the ALB security group.
- RDS security group accepts TCP/3306 only from the Orders API security group.
- ECS tasks and RDS do not receive public IP addresses. RDS is deployed in isolated private database subnets.
- ECS task execution roles retrieve ECR images, write CloudWatch logs, and fetch only the Orders API secrets. Workload task roles are separate and do not receive broad AWS permissions.

## State and environment isolation

Both environments reuse `infra/` but use different `.tfvars` and S3 backend keys. Never point both environments at the same state key. The S3 bucket should have versioning, server-side encryption, and narrowly scoped IAM access. The S3 backend lockfile is enabled.

## Release lifecycle

A PR validates source and Terraform. A merge to `main` builds SHA-tagged images once and deploys those exact artifacts to staging. Smoke tests must pass before the protected production environment can approve the deployment. ECS deployment circuit breakers provide an automatic rollback path; the runbook provides a task-definition rollback command.
