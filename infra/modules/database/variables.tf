variable "name_prefix" {
  description = "Prefix for database resources."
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

variable "subnet_ids" {
  description = "Private database subnet IDs."
  type        = list(string)
}

variable "security_group_id" {
  description = "RDS security group ID."
  type        = string
}

variable "tags" {
  description = "Common resource tags."
  type        = map(string)
  default     = {}
}


variable "instance_class" {
  description = "RDS instance class for the environment."
  type        = string
}

variable "multi_az" {
  description = "Whether to enable Multi-AZ deployment."
  type        = bool
}

variable "backup_retention_days" {
  description = "Number of days to retain database backups."
  type        = number

  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 35
    error_message = "Backup retention must be between 1 and 35 days."
  }
}

