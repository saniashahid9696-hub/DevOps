output "alb_arn" {
  description = "Application Load Balancer ARN."
  value       = aws_lb.this.arn
}

output "alb_dns_name" {
  description = "Application Load Balancer DNS name."
  value       = aws_lb.this.dns_name
}

output "alb_zone_id" {
  description = "Application Load Balancer hosted zone ID."
  value       = aws_lb.this.zone_id
}

output "orders_api_target_group_arn" {
  description = "Orders API target group ARN."
  value       = aws_lb_target_group.orders_api.arn
}

output "notify_svc_target_group_arn" {
  description = "Notify service target group ARN."
  value       = aws_lb_target_group.notify_svc.arn
}
output "alb_arn_suffix" {
  description = "ALB ARN suffix used by CloudWatch metrics."
  value       = aws_lb.this.arn_suffix
}

output "orders_api_target_group_arn_suffix" {
  description = "Orders target group ARN suffix used by CloudWatch metrics."
  value       = aws_lb_target_group.orders_api.arn_suffix
}

output "notify_svc_target_group_arn_suffix" {
  description = "Notify target group ARN suffix used by CloudWatch metrics."
  value       = aws_lb_target_group.notify_svc.arn_suffix
}
