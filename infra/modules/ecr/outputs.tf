output "orders_api_repository_url" {
  description = "ECR repository URL for Orders API."
  value       = aws_ecr_repository.orders_api.repository_url
}

output "notify_svc_repository_url" {
  description = "ECR repository URL for Notify service."
  value       = aws_ecr_repository.notify_svc.repository_url
}

output "orders_api_repository_arn" {
  description = "ECR repository ARN for Orders API."
  value       = aws_ecr_repository.orders_api.arn
}

output "notify_svc_repository_arn" {
  description = "ECR repository ARN for Notify service."
  value       = aws_ecr_repository.notify_svc.arn
}
