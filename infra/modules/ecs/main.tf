
resource "aws_ecs_cluster" "this" {
  name = "${var.name_prefix}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = var.tags
}

resource "aws_ecs_cluster_capacity_providers" "this" {
  cluster_name = aws_ecs_cluster.this.name

  capacity_providers = ["FARGATE", "FARGATE_SPOT"]

  default_capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight            = 1
    base              = 1
  }
}

resource "aws_cloudwatch_log_group" "orders_api" {
  name              = "/ecs/${var.name_prefix}/orders-api"
  retention_in_days = var.log_retention_days

  tags = var.tags
}

resource "aws_cloudwatch_log_group" "notify_svc" {
  name              = "/ecs/${var.name_prefix}/notify-svc"
  retention_in_days = var.log_retention_days

  tags = var.tags
}

resource "aws_ecs_service" "orders_api" {
  name            = "${var.name_prefix}-orders-api"
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.orders_api.arn
  desired_count   = var.orders_api_desired_count

  launch_type      = "FARGATE"
  platform_version = "LATEST"

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  health_check_grace_period_seconds = 60

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.orders_api_security_group_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.orders_api_target_group_arn
    container_name   = "orders-api"
    container_port   = 8000
  }

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  tags = var.tags

  depends_on = [aws_cloudwatch_log_group.orders_api]
}

resource "aws_ecs_service" "notify_svc" {
  name            = "${var.name_prefix}-notify-svc"
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.notify_svc.arn
  desired_count   = var.notify_svc_desired_count

  launch_type      = "FARGATE"
  platform_version = "LATEST"

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  health_check_grace_period_seconds = 60

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.notify_svc_security_group_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.notify_svc_target_group_arn
    container_name   = "notify-svc"
    container_port   = 3000
  }

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  tags = var.tags

  depends_on = [aws_cloudwatch_log_group.notify_svc]
}


