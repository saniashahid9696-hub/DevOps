variable "name_prefix" { type = string }
variable "alarm_email" {
  type        = string
  default     = null
  nullable    = true
  description = "Optional email address for alarm notifications. Confirm the SNS subscription email."
}
variable "alb_arn_suffix" { type = string }
variable "orders_target_group_arn_suffix" { type = string }
variable "notify_target_group_arn_suffix" { type = string }
variable "ecs_cluster_name" { type = string }
variable "orders_service_name" { type = string }
variable "notify_service_name" { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}
