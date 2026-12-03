
output "cluster_id" {
  description = "ECS cluster ID."
  value       = aws_ecs_cluster.this.id
}

output "cluster_arn" {
  description = "ECS cluster ARN."
  value       = aws_ecs_cluster.this.arn
}

output "cluster_name" {
  description = "ECS cluster name."
  value       = aws_ecs_cluster.this.name
}

output "orders_api_service_name" {
  description = "Orders API ECS service name."
  value       = aws_ecs_service.orders_api.name
}

output "notify_svc_service_name" {
  description = "Notify service ECS service name."
  value       = aws_ecs_service.notify_svc.name
}

output "orders_api_task_definition_arn" {
  description = "Orders API task definition ARN."
  value       = aws_ecs_task_definition.orders_api.arn
}

output "notify_svc_task_definition_arn" {
  description = "Notify service task definition ARN."
  value       = aws_ecs_task_definition.notify_svc.arn
}

