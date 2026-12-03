
output "orders_api_execution_role_arn" {
  description = "Orders API ECS task execution role ARN."
  value       = aws_iam_role.orders_api_execution.arn
}

output "notify_svc_execution_role_arn" {
  description = "Notify service ECS task execution role ARN."
  value       = aws_iam_role.notify_svc_execution.arn
}

output "orders_api_task_role_arn" {
  description = "Orders API application task role ARN."
  value       = aws_iam_role.orders_api.arn
}

output "notify_svc_task_role_arn" {
  description = "Notify service application task role ARN."
  value       = aws_iam_role.notify_svc.arn
}

