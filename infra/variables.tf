variable "aws_region" {
  description = "AWS region for deploying infrastructure."
  type        = string
  default     = "us-west-2"
}

variable "environment" {
  description = "Deployment environment."
  type        = string

  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "Environment must be staging or production."
  }
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDR blocks."
  type        = list(string)
  default     = ["10.20.1.0/24", "10.20.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "Private application subnet CIDR blocks."
  type        = list(string)
  default     = ["10.20.11.0/24", "10.20.12.0/24"]
}

variable "database_subnet_cidrs" {
  description = "Private database subnet CIDR blocks."
  type        = list(string)
  default     = ["10.20.21.0/24", "10.20.22.0/24"]
}

variable "single_nat_gateway" {
  description = "Whether to use one NAT Gateway for the environment."
  type        = bool
  default     = true
}


variable "orders_api_image" {
  description = "Immutable container image URI for the Orders API."
  type        = string
}

variable "notify_svc_image" {
  description = "Immutable container image URI for the Notify service."
  type        = string
}

variable "django_allowed_hosts" {
  description = "Comma-separated hostnames allowed by Django."
  type        = string

  validation {
    condition     = length(trimspace(var.django_allowed_hosts)) > 0
    error_message = "Django allowed hosts must not be empty."
  }
}

variable "database_instance_class" {
  description = "RDS instance class for the environment."
  type        = string
}

variable "database_multi_az" {
  description = "Enable Multi-AZ for the database."
  type        = bool
}

variable "database_backup_retention_days" {
  description = "Database backup retention period in days."
  type        = number

  validation {
    condition     = var.database_backup_retention_days >= 1 && var.database_backup_retention_days <= 35
    error_message = "Database backup retention must be between 1 and 35 days."
  }
}



variable "orders_api_cpu" {
  description = "Orders API task CPU units."
  type        = string
}

variable "orders_api_memory" {
  description = "Orders API task memory in MiB."
  type        = string
}

variable "notify_svc_cpu" {
  description = "Notify service task CPU units."
  type        = string
}

variable "notify_svc_memory" {
  description = "Notify service task memory in MiB."
  type        = string
}

variable "orders_api_desired_count" {
  description = "Desired number of Orders API tasks."
  type        = number
}

variable "notify_svc_desired_count" {
  description = "Desired number of Notify service tasks."
  type        = number
}

variable "ecs_log_retention_days" {
  description = "CloudWatch ECS log retention in days."
  type        = number
}
variable "acm_certificate_arn" {
  description = "ACM certificate ARN in us-west-2 for the ALB HTTPS listener. Null keeps HTTP-only bootstrap mode."
  type        = string
  default     = null
  nullable    = true
}

variable "alarm_email" {
  description = "Optional email address subscribed to CloudWatch alarm notifications."
  type        = string
  default     = null
  nullable    = true
}
