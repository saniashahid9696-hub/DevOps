output "vpc_id" {
  description = "VPC ID."
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private application subnet IDs."
  value       = module.network.private_subnet_ids
}

output "database_subnet_ids" {
  description = "Private database subnet IDs."
  value       = module.network.database_subnet_ids
}

output "availability_zones" {
  description = "Availability Zones used by the network."
  value       = module.network.availability_zones
}


output "alb_dns_name" {
  description = "Public DNS name of the Application Load Balancer."
  value       = module.alb.alb_dns_name
}

output "ecs_cluster_name" {
  description = "ECS cluster name."
  value       = module.ecs.cluster_name
}

output "orders_api_service_name" {
  description = "Orders API ECS service name."
  value       = module.ecs.orders_api_service_name
}

output "notify_svc_service_name" {
  description = "Notify service ECS service name."
  value       = module.ecs.notify_svc_service_name
}

output "database_endpoint" {
  description = "Private RDS database endpoint."
  value       = module.database.database_endpoint
}

output "database_name" {
  description = "Application database name."
  value       = module.database.database_name
}

output "orders_api_security_group_id" {
  description = "Orders API security group ID for one-off migration tasks."
  value       = module.security.orders_api_security_group_id
}

output "orders_api_task_definition_arn" {
  description = "Orders API task definition ARN."
  value       = module.ecs.orders_api_task_definition_arn
}
