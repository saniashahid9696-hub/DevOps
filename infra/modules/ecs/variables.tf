
variable "name_prefix" {
  description = "Prefix used to name ECS resources."
  type        = string
}

variable "environment" {
  description = "Deployment environment."
  type        = string

  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "Environment must be staging or production."
  }
}

variable "aws_region" {
  description = "AWS region for ECS and CloudWatch."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnets where ECS tasks will run."
  type        = list(string)
}

variable "orders_api_security_group_id" {
  description = "Security group for the Orders API service."
  type        = string
}

variable "notify_svc_security_group_id" {
  description = "Security group for the Notify service."
  type        = string
}

variable "orders_api_target_group_arn" {
  description = "ALB target group ARN for the Orders API."
  type        = string
}

variable "notify_svc_target_group_arn" {
  description = "ALB target group ARN for the Notify service."
  type        = string
}

variable "orders_api_execution_role_arn" {
  description = "Orders API ECS task execution role ARN."
  type        = string
}

variable "notify_svc_execution_role_arn" {
  description = "Notify service ECS task execution role ARN."
  type        = string
}

variable "orders_api_task_role_arn" {
  description = "Orders API task role ARN."
  type        = string
}

variable "notify_svc_task_role_arn" {
  description = "Notify service task role ARN."
  type        = string
}

variable "orders_api_image" {
  description = "Complete immutable image URI for the Orders API."
  type        = string
}

variable "notify_svc_image" {
  description = "Complete immutable image URI for the Notify service."
  type        = string
}

variable "database_endpoint" {
  description = "RDS database endpoint."
  type        = string
}

variable "database_name" {
  description = "Application database name."
  type        = string
  default     = "ordersdb"
}

variable "database_secret_arn" {
  description = "ARN of the RDS-managed credentials secret."
  type        = string
}

variable "orders_api_desired_count" {
  description = "Desired number of Orders API tasks."
  type        = number
  default     = 1
}

variable "notify_svc_desired_count" {
  description = "Desired number of Notify service tasks."
  type        = number
  default     = 1
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Tags applied to ECS resources."
  type        = map(string)
  default     = {}
}

variable "django_secret_arn" {
  description = "Secrets Manager ARN containing the Django secret key."
  type        = string
}

variable "django_allowed_hosts" {
  description = "Comma-separated allowed hostnames for Django."
  type        = string
}
variable "orders_api_cpu" {
  description = "CPU units allocated to the Orders API task."
  type        = string
}

variable "orders_api_memory" {
  description = "Memory in MiB allocated to the Orders API task."
  type        = string
}

variable "notify_svc_cpu" {
  description = "CPU units allocated to the Notify service task."
  type        = string
}

variable "notify_svc_memory" {
  description = "Memory in MiB allocated to the Notify service task."
  type        = string
}