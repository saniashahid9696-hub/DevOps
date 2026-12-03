# AWS DevOps Assignment — Orders API and Notification Service

A beginner-friendly reference implementation for the AWS Infrastructure & CI/CD assignment. It uses Django + MySQL for `orders-api`, Node.js for `notify-svc`, Docker Compose for local development, Terraform for AWS, ECS Fargate for compute, and GitHub Actions with OIDC for CI/CD.

> **Safety first:** the assignment explicitly says not to provision paid AWS resources without approval. Run the local tests and Terraform validation first. `terraform plan` is read-only but can require AWS access; `terraform apply` creates billable resources. Do not run `apply` until your reviewer/manager approves the cost.

## 1. Architecture

```mermaid
flowchart TB
  User[Users / Browser] --> ALB[Public Application Load Balancer]
  ALB -->|/orders/*| Orders[ECS Fargate: orders-api]
  ALB -->|/notify/*| Notify[ECS Fargate: notify-svc]
  Orders -->|3306, private SG only| RDS[(Private RDS MySQL)]
  Orders --> Secrets[AWS Secrets Manager]
  Orders --> Logs1[CloudWatch Logs]
  Notify --> Logs2[CloudWatch Logs]
  ALB --> CW[CloudWatch Alarms]
  Orders --> CW
  Notify --> CW
  CW --> SNS[Amazon SNS email notification]
  subgraph VPC[Two-AZ VPC]
    ALB
    subgraph Private[Private application subnets]
      Orders
      Notify
    end
    subgraph DB[Private database subnets]
      RDS
    end
  end
  GH[GitHub Actions] -->|OIDC short-lived role| ECR[Amazon ECR]
  ECR --> Orders
  ECR --> Notify
  GH -->|Terraform plan/apply| AWS[AWS infrastructure]
```

### AWS components

- **VPC:** two Availability Zones, public ALB subnets, private ECS subnets, and isolated database subnets.
- **NAT Gateway:** private ECS tasks use outbound NAT for ECR image pulls, CloudWatch Logs, and Secrets Manager. Staging uses one NAT to reduce cost; production uses one per AZ for availability.
- **ECS Fargate:** separate task definitions and services; private IPs only; health checks, rolling deployment, and deployment circuit breaker rollback.
- **ECR:** two private repositories, one per service. GitHub tags images with the full commit SHA; never use `latest`.
- **RDS MySQL:** private, encrypted storage, automated backups, environment-specific retention, and security group ingress only from Orders API.
- **ALB:** public, separate target groups, path-based routing. When an ACM certificate ARN is supplied, port 80 redirects to HTTPS on 443. Without a certificate the stack intentionally runs HTTP-only bootstrap mode; HTTPS is not considered complete until you provide a valid certificate.
- **Secrets Manager:** RDS-managed master password and generated Django key. ECS injects them at task startup; only the Orders API task execution role can read them.
- **CloudWatch:** per-environment/per-service log groups and alarms. SNS sends email notifications when configured.
- **S3 backend:** separate state keys for staging and production, bucket encryption, and S3 native lockfile support.

## 2. Repository layout

```text
.github/workflows/       PR validation and main-branch deploy workflows
apps/orders-api/         Django REST endpoints, MySQL model and tests
apps/notify-svc/         Express service and tests
infra/                   Reusable Terraform root
infra/modules/            network, security, alb, ecs, ecr, iam, database, monitoring
infra/environments/       staging/production tfvars and backend keys
infra/shared/             shared ECR resources (optional shared state)
infra/bootstrap-state/    optional Terraform for creating an S3 backend bucket
scripts/                  operational helpers
RUNBOOK.md                deployment rollback and RDS recovery procedures
docker-compose.yml        local three-container stack
```

## 3. Prerequisites

Install these on Windows (PowerShell) or Linux/macOS:

- Git
- Docker Desktop (Windows) or Docker Engine + Docker Compose
- Python 3.12
- Node.js 22 and npm
- Terraform 1.17.2
- AWS CLI v2

Verify:

```bash
git --version
docker --version
docker compose version
python --version
node --version
npm --version
terraform version
aws --version
```

AWS region: `us-west-2` (Oregon). Account ID configured for this repository: `200268988035`.
Terraform state bucket: `devops-assignment-tf-state-200268988035-us-west-2`.

## 4. Run locally first

From the repository root, first create your local environment file:

```powershell
Copy-Item .env.example .env
# Open .env and replace the sample values with local-only values.
docker compose up --build -d
docker compose ps
```

The MySQL health check must pass before Django starts. The Orders API container runs Django migrations at startup in local Compose. Test endpoints:

```bash
curl http://localhost:8000/health
curl http://localhost:8000/orders
curl http://localhost:3000/health
curl http://localhost:3000/notify
```

Expected: each health endpoint returns HTTP 200; `/orders` returns the sample rows created by migration `0002_seed_sample_orders`; `/notify` returns a JSON confirmation and the request is logged by Node.

View logs and stop the stack:

```bash
docker compose logs -f orders-api notify-svc mysql
docker compose down
# To delete local sample DB data too:
docker compose down -v
```

The `.env` file contains local development values only. It is ignored by Git and must never be reused in AWS or production.

### Run application tests without Docker

```bash
# Orders API (SQLite is used only for unit tests)
cd apps/orders-api
python -m venv .venv
# Windows: .venv\Scripts\activate
# Linux/macOS: source .venv/bin/activate
python -m pip install -r requirements.txt
python -m pip install ruff==0.14.10
$env:DJANGO_SECRET_KEY="ci-test-secret"  # PowerShell
$env:DJANGO_TEST_SQLITE="1"
$env:DJANGO_ALLOWED_HOSTS="localhost,127.0.0.1,testserver"
python manage.py test
ruff check .
ruff format --check .

# Notify service (new terminal)
cd apps/notify-svc
npm ci
npm run lint
npm test
```

For bash, use `export DJANGO_SECRET_KEY=...`, `export DJANGO_TEST_SQLITE=1`, and `export DJANGO_ALLOWED_HOSTS=...` instead of PowerShell `$env:` syntax.

## 5. Terraform environments and state

Terraform is one reusable codebase with different `.tfvars` and backend keys:

- Staging: `infra/environments/staging.tfvars`, state key `staging/terraform.tfstate`
- Production: `infra/environments/production.tfvars`, state key `production/terraform.tfstate`

The S3 bucket must already exist and have versioning + encryption enabled. The S3 backend uses `use_lockfile = true` for state locking. Do not commit `.tfstate`, `.tfplan`, or secrets. Terraform state may still contain sensitive resource metadata; restrict S3 access to the Terraform roles and enable bucket versioning/encryption.

The existing S3 bucket was supplied by the user. Confirm it is in `us-west-2` and versioned before proceeding:

```powershell
aws sts get-caller-identity
aws s3api get-bucket-location --bucket devops-assignment-tf-state-200268988035-us-west-2
aws s3api get-bucket-versioning --bucket devops-assignment-tf-state-200268988035-us-west-2
aws s3api get-bucket-encryption --bucket devops-assignment-tf-state-200268988035-us-west-2
```

### Shared ECR state

The two ECR repositories have already been created in your AWS account and are tracked in the separate shared Terraform state:

- `devops-assignment-orders-api`
- `devops-assignment-notify-svc`

The shared state key is `shared/terraform.tfstate` in your existing S3 bucket. You do **not** need to create these repositories again. To confirm the state is connected and there are no unexpected changes:

```powershell
terraform -chdir=infra/shared init -reconfigure -backend-config=backend.hcl
terraform -chdir=infra/shared plan
terraform -chdir=infra/shared state list
```

The state should list both ECR repository resources. If the plan proposes creating duplicate repositories or destroying/replacing existing repositories, stop and do not apply it. `infra/shared/backend.hcl` points to the existing state bucket. GitHub Actions will build and push your first commit-SHA images to these repositories once OIDC is configured.

### Validate without creating AWS resources

```powershell
terraform -chdir=infra fmt -recursive
terraform -chdir=infra init -backend=false
terraform -chdir=infra validate
terraform -chdir=infra/shared init -backend=false
terraform -chdir=infra/shared validate
```

Formatting and validation do not provision AWS resources. A remote-backend `plan` needs AWS credentials, an initialized state bucket, and valid image URIs. Plan each environment separately:

```powershell
terraform -chdir=infra init -reconfigure -backend-config=environments/staging.backend.hcl
terraform -chdir=infra plan -var-file=environments/staging.tfvars `
  -var="orders_api_image=200268988035.dkr.ecr.us-west-2.amazonaws.com/devops-assignment-orders-api:plan-placeholder" `
  -var="notify_svc_image=200268988035.dkr.ecr.us-west-2.amazonaws.com/devops-assignment-notify-svc:plan-placeholder" `
  -var="django_allowed_hosts=localhost"
```

For production, repeat with `production.backend.hcl` and `production.tfvars`. Use `-reconfigure` when switching backend keys. Do not run `terraform apply` until you have approval and reviewed the plan.

### Domain and HTTPS prerequisite

You must own a domain and have a DNS hosted zone (for example, Route 53). Request or import a public ACM certificate in **us-west-2**, validate it using DNS, then provide its ARN as `acm_certificate_arn`. Set `django_allowed_hosts` to the public hostname(s), and create a DNS alias record pointing the hostname to the ALB. A certificate in another region will not work with this ALB.

## 6. IAM and GitHub Actions OIDC setup

Do not create long-lived AWS access keys for GitHub. Create an IAM OIDC provider for `token.actions.githubusercontent.com`, then create separate IAM roles for:

1. `GitHubActionsTerraformPlanRole` — read-only access needed for plan, plus access to the correct state object and lockfile.
2. `GitHubActionsStagingDeployRole` — staging Terraform changes, ECR push, and ECS deploy permissions.
3. `GitHubActionsProductionDeployRole` — production deployment permissions, trust restricted to the repository and `main` branch (or protected GitHub environment subject).

Trust policy should restrict `aud` to `sts.amazonaws.com` and `sub` to this exact repository. For deployment roles, restrict the subject to `repo:saniashahid9696-hub/DevOps:environment:staging` or `...:environment:production` if GitHub Environments are used. For the PR plan role use the PR subject `repo:saniashahid9696-hub/DevOps:pull_request`. Keep permissions scoped to the relevant ECR repositories, ECS services/task definitions, CloudWatch, Secrets Manager, and state objects. IAM permissions differ by deployment operation; do not blindly attach `AdministratorAccess`.

In GitHub → Settings → Secrets and variables → Actions → Variables, create:

| Variable | Value |
|---|---|
| `TF_PLAN_ROLE_ARN` | ARN of read-only plan role |
| `STAGING_AWS_ROLE_ARN` | ARN of staging deploy role |
| `PRODUCTION_AWS_ROLE_ARN` | ARN of production deploy role |
| `STAGING_ALLOWED_HOSTS` | Staging hostname (or `*` only for short-lived bootstrap testing) |
| `PRODUCTION_ALLOWED_HOSTS` | Production hostname |
| `STAGING_ACM_CERTIFICATE_ARN` | Valid ACM ARN in us-west-2, or blank only for HTTP bootstrap |
| `PRODUCTION_ACM_CERTIFICATE_ARN` | Valid ACM ARN in us-west-2, or blank only for HTTP bootstrap |
| `STAGING_BASE_URL` | Full URL, e.g. `https://staging.example.com` |
| `PRODUCTION_BASE_URL` | Full URL, e.g. `https://api.example.com` |
| `ALARM_EMAIL` | Optional engineering email for SNS alarm delivery |

Create GitHub Environments named `staging` and `production`. In `production`, enable **Required reviewers** and restrict deployment branches to `main`. This is the manual approval gate. The production workflow uses the exact same commit-SHA image tags that passed staging.

## 7. CI/CD workflow

- **Pull request:** lint, unit tests, Docker builds, Terraform formatting and validation. If `TF_PLAN_ROLE_ARN` is configured, the workflow also creates a staging Terraform plan. It never applies or deploys production.
- **Merge to main:** retests, builds both images once, tags each with `${GITHUB_SHA}`, pushes to ECR, applies staging, waits for ECS stability, and smoke-tests `/health`, `/orders`, and `/notify`.
- **Production:** waits for the protected `production` environment approval, then applies the same immutable image tags to production and smoke-tests them.
- **Rollback:** ECS deployment circuit breaker is enabled. It rolls a failed service deployment back to the last completed deployment. The manual CLI process is in `RUNBOOK.md`.

## 8. Logging, monitoring and reliability

CloudWatch log groups are created separately for each environment and service:

- `/ecs/devops-assignment-staging/orders-api`
- `/ecs/devops-assignment-staging/notify-svc`
- `/ecs/devops-assignment-production/orders-api`
- `/ecs/devops-assignment-production/notify-svc`

Retention is 14 days in staging and 90 days in production. Application logs go to stdout/stderr and ECS forwards them through the `awslogs` driver. Gunicorn access logs record the URL path without query strings; Notify logs method and path only. Do not log request authorization headers, passwords, secret values, or full database connection strings.

Terraform creates these alarms (per environment):

| Alarm | Threshold | Evaluation | Reason |
|---|---:|---|---|
| Combined ALB/target HTTP 5xx rate | > 5% | 2 consecutive 1-minute periods | Metric math divides ALB + both target-group 5xx counts by total requests; avoids alerting when there is no traffic |
| Orders ECS CPU | > 80% | 3 consecutive 5-minute periods | Sustained CPU pressure over 15 minutes |
| Notify ECS CPU | > 80% | 3 consecutive 5-minute periods | Same baseline for the notification workload |
| Orders unhealthy targets | >= 1 | 2 consecutive 1-minute periods | Detect an unavailable Orders target quickly |
| Notify unhealthy targets | >= 1 | 2 consecutive 1-minute periods | Detect an unavailable Notify target quickly |

Alarms publish to an SNS topic. Set `ALARM_EMAIL` and confirm the subscription email to receive notifications. Thresholds are starter values; tune them after observing normal traffic and error budgets. ECS Container Insights is enabled. Memory and RDS storage/connection alarms are sensible next additions.

### RDS backups, PITR, RPO and RTO

- Staging backup retention: 7 days. Production: 35 days (maximum standard automated-backup retention), with Multi-AZ enabled.
- RDS automated backups support point-in-time restore within the retention window. A restore creates a **new DB instance**; it does not overwrite the failed one.
- Expected RPO: within the automated-backup/PITR window (typically to a recent point in time; actual recovery point depends on AWS backup availability and transaction logs).
- Expected RTO: not guaranteed; allow tens of minutes to hours for instance restore, DNS/secret update, ECS restart, and validation. Test recovery to measure it.
- After restore, update the database host in the Orders API runtime configuration/secret, force a new ECS deployment, then verify `/orders` and row counts. The application reads connection details from environment variables at startup.

## 9. Estimated monthly AWS cost

This is an order-of-magnitude estimate, not a quote. It assumes us-west-2, 730 hours/month, low traffic, no large data transfer, one small MySQL instance per environment, two services per environment, ALB per environment, and NAT gateways. NAT Gateway hourly and data-processing charges, RDS class/Multi-AZ, Fargate task size/runtime, CloudWatch ingestion, and data transfer are the main cost drivers.

| Environment | Rough estimate/month | Main assumptions |
|---|---:|---|
| Staging | USD 100–180 | One NAT Gateway, one small RDS instance, one ALB, one task per service, modest logs |
| Production | USD 250–450 | Two NAT Gateways, Multi-AZ RDS, one ALB, two tasks per service, 90-day logs |
| Total | USD 350–630 | Before unusual data transfer, high log ingestion, snapshots, or support plans |

Use the AWS Pricing Calculator with the exact chosen RDS class, Fargate CPU/memory/count, NAT data processing, ALB LCU, ECR storage, CloudWatch ingestion, and backup storage before approval. Destroy temporary staging resources when no longer needed. Do not create infrastructure just to obtain a plan.

## 10. Architectural decisions and trade-offs

- **ECS Fargate instead of EKS:** fewer moving parts and no Kubernetes control-plane management for a two-service assignment.
- **Separate staging and production states:** prevents accidental cross-environment state changes.
- **Single NAT in staging / per-AZ NAT in production:** reduces staging cost while retaining production AZ-level egress resilience.
- **RDS-managed master password:** avoids plaintext DB credentials in Terraform variables. Terraform state still contains sensitive resource metadata; protect state access.
- **Commit SHA image tags:** immutable traceability and exact promotion from staging to production.
- **ECS deployment circuit breaker:** automatic rollback when a new deployment cannot reach steady state.
- **Optional ACM ARN:** the environment cannot be HTTPS-ready without a domain and valid regional certificate; this prerequisite is explicit rather than fabricated.

## 11. Known limitations and production hardening

- No domain or ACM certificate is included because the domain/hosted zone was not supplied. HTTPS is enabled only after you provide a certificate ARN and DNS records.
- Terraform plan/apply and AWS smoke tests have not been run from this workspace because Terraform, Docker, and AWS credentials are not available here. Run the commands yourself and retain the actual output; do not claim a test passed until it does.
- Production-grade follow-ups: WAF, VPC endpoints to reduce NAT dependency, stricter egress allowlists, autoscaling policies, RDS Performance Insights, memory/RDS alarms, secret rotation, image vulnerability scanning, dependency update automation, load tests, database migration compatibility tests, and a tested cross-region DR plan.
- Database migrations are a controlled release operation. Do not run migrations concurrently in every web task in a production system. Use a one-off ECS task and backward-compatible expand/contract migrations for zero-downtime releases.

## 12. Validation checklist

- [ ] `docker compose up --build -d` succeeds and all three containers are healthy.
- [ ] `/health`, `/orders`, and `/notify` return expected responses.
- [ ] Notify request appears in `docker compose logs notify-svc`.
- [ ] Container users are non-root (`docker compose exec orders-api id`; `docker compose exec notify-svc id`).
- [ ] Both app test suites and lint commands pass.
- [ ] `terraform fmt -check -recursive` passes.
- [ ] Terraform `validate` passes for root and shared states.
- [ ] Staging and production plans reviewed separately.
- [ ] GitHub OIDC roles and production approval are configured.
- [ ] CloudWatch log groups and alarms are present after approved apply.
- [ ] RDS restore procedure has been rehearsed.
- [ ] No secrets, state files, plan files, or local `.env` files are committed.
