# GitHub Actions OIDC — beginner setup

The pipeline uses short-lived AWS role sessions. You do **not** create an IAM user access key for GitHub Actions.

## A. Create the GitHub identity provider (once per AWS account)

In AWS Console:

1. Open **IAM → Identity providers → Add provider**.
2. Provider type: **OpenID Connect**.
3. Provider URL: `https://token.actions.githubusercontent.com`.
4. Audience: `sts.amazonaws.com`.
5. Add provider.

If this provider already exists, reuse it; do not create a duplicate.

## B. Create three IAM roles

Create roles under **IAM → Roles → Create role → Web identity** and select the GitHub provider. The trust policy templates in `infra/iam/` contain the exact repository and subject restrictions:

- `github-oidc-trust-pr-plan.json`: only pull request workflow token.
- `github-oidc-trust-staging.json`: only the GitHub `staging` environment.
- `github-oidc-trust-production.json`: only the GitHub `production` environment.

Suggested role names:

- `GitHubActionsTerraformPlanRole`
- `GitHubActionsStagingDeployRole`
- `GitHubActionsProductionDeployRole`

An older role named `GitHubActionsEcsEcrRole` was used in earlier setup, but its trust policy was previously scoped to a different GitHub owner/repository (`spartans111/*`). Do not use that role for this repository until its trust policy has been deliberately replaced and reviewed. Creating the three new roles keeps PR planning, staging, and production permissions separated.

For each role, open **Trust relationships → Edit trust policy** and paste the matching JSON. This is important: the production role trust is limited to the protected production environment. Do not replace the `sub` condition with `*`.

CLI alternative (run from the repository root after the OIDC provider exists):

```bash
aws iam create-role --role-name GitHubActionsTerraformPlanRole \
  --assume-role-policy-document file://infra/iam/github-oidc-trust-pr-plan.json
aws iam create-role --role-name GitHubActionsStagingDeployRole \
  --assume-role-policy-document file://infra/iam/github-oidc-trust-staging.json
aws iam create-role --role-name GitHubActionsProductionDeployRole \
  --assume-role-policy-document file://infra/iam/github-oidc-trust-production.json
```

If a role already exists, update its trust policy rather than creating a duplicate:

```bash
aws iam update-assume-role-policy --role-name GitHubActionsTerraformPlanRole \
  --policy-document file://infra/iam/github-oidc-trust-pr-plan.json
```

## C. Attach permissions carefully

The trust policy only answers **who can assume the role**; the role still needs a permissions policy. Use separate custom policies:

- **Plan role:** read/list/describe permissions for the Terraform-managed AWS services and S3 state access only to the staging state key and its `.tflock` lock object.
- **Staging deploy role:** ECR push permissions for the two assignment repositories, Terraform create/update/read permissions for the staging resources, access to the staging state key/lock object, and `iam:PassRole` only for the ECS task execution/task roles created for this project.
- **Production deploy role:** same categories, but scoped to production resource names/state key. Keep its trust policy bound to the protected `production` GitHub Environment.

Terraform must create VPC, subnets, routes, NAT gateways, security groups, ALB, ECS, IAM task roles, RDS, Secrets Manager, CloudWatch, SNS, and ECR resources. Some AWS create/list APIs do not support resource-level ARNs, so a truly least-privilege Terraform execution policy must be tailored to the actual actions in the plan. Start with an action allow-list for only these services, restrict `iam:PassRole` to the project ECS roles, and avoid attaching `AdministratorAccess`. Ask the AWS administrator to review the plan-derived policy before allowing production deployment.

The plan role must be read-only for AWS infrastructure. S3 state locking is the exception: Terraform needs to create/delete the `.tflock` object. Restrict S3 object access to `staging/terraform.tfstate` and `staging/terraform.tfstate.tflock`; the deploy roles also need their own environment state key. The bucket itself should remain encrypted and versioned.

## D. Add role ARNs to GitHub

After creating the roles, copy their ARN values. In GitHub repository **Settings → Secrets and variables → Actions → Variables**, add:

- `TF_PLAN_ROLE_ARN`
- `STAGING_AWS_ROLE_ARN`
- `PRODUCTION_AWS_ROLE_ARN`

These are role ARNs, not secrets/passwords. The workflows use OIDC to assume them.

## E. Protect production

In GitHub repository **Settings → Environments**:

1. Create `staging` (no required reviewer needed for this assignment).
2. Create `production`.
3. Add at least one required reviewer to `production`.
4. Restrict allowed deployment branches to `main`.

The `deploy-production` job cannot continue until a reviewer approves it. The AWS production role also trusts only the `production` environment subject.
