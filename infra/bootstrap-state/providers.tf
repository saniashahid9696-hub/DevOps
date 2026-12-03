provider "aws" {
  region = "us-west-2"

  default_tags {
    tags = {
      Project   = "devops-assignment"
      ManagedBy = "Terraform"
      Purpose   = "Terraform State Storage"
    }
  }
}