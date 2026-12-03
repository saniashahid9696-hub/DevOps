locals {
  name_prefix = "devops-assignment-${var.environment}"

  common_tags = {
    Project     = "devops-assignment"
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
