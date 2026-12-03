
data "aws_iam_policy_document" "ecs_tasks_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

# Orders API execution role
resource "aws_iam_role" "orders_api_execution" {
  name               = "${var.name_prefix}-orders-api-execution-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume_role.json

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "orders_api_execution" {
  role       = aws_iam_role.orders_api_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Notify service execution role
resource "aws_iam_role" "notify_svc_execution" {
  name               = "${var.name_prefix}-notify-svc-execution-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume_role.json

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "notify_svc_execution" {
  role       = aws_iam_role.notify_svc_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Orders API application task role
resource "aws_iam_role" "orders_api" {
  name               = "${var.name_prefix}-orders-api-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume_role.json

  tags = var.tags
}

# Notify service application task role
resource "aws_iam_role" "notify_svc" {
  name               = "${var.name_prefix}-notify-svc-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume_role.json

  tags = var.tags
}

# Only Orders API can retrieve database and Django secrets
resource "aws_iam_role_policy" "orders_api_secrets_access" {
  name = "${var.name_prefix}-orders-api-secrets-access"
  role = aws_iam_role.orders_api_execution.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "secretsmanager:GetSecretValue"
        ]

        Resource = [
          var.database_secret_arn,
          var.django_secret_arn
        ]
      }
    ]
  })
}
