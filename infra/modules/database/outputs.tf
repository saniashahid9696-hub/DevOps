output "database_endpoint" {
  description = "RDS MySQL endpoint."
  value       = aws_db_instance.mysql.address
}

output "database_port" {
  description = "RDS MySQL port."
  value       = aws_db_instance.mysql.port
}

output "database_name" {
  description = "Application database name."
  value       = aws_db_instance.mysql.db_name
}

output "database_secret_arn" {
  description = "AWS-managed database credentials secret ARN."
  value       = aws_db_instance.mysql.master_user_secret[0].secret_arn
}

output "database_identifier" {
  description = "RDS instance identifier."
  value       = aws_db_instance.mysql.identifier
}

output "django_secret_arn" {
  description = "Secrets Manager ARN for the Django secret key."
  value       = aws_secretsmanager_secret.django.arn
}
