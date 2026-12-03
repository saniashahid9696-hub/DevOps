variable "name_prefix" {
  description = "Prefix for IAM role names."
  type        = string
}

variable "tags" {
  description = "Common resource tags."
  type        = map(string)
  default     = {}
}

variable "database_secret_arn" {
  description = "ARN of the database secret required by ECS."
  type        = string
}

variable "django_secret_arn" {
  description = "ARN of the Django application secret."
  type        = string
}