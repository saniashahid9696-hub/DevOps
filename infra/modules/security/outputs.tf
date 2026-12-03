output "alb_security_group_id" {
  description = "Security group ID for the ALB."
  value       = aws_security_group.alb.id
}

output "orders_api_security_group_id" {
  description = "Security group ID for Orders API."
  value       = aws_security_group.orders_api.id
}

output "notify_svc_security_group_id" {
  description = "Security group ID for Notify service."
  value       = aws_security_group.notify_svc.id
}

output "rds_mysql_security_group_id" {
  description = "Security group ID for RDS MySQL."
  value       = aws_security_group.rds_mysql.id
}
