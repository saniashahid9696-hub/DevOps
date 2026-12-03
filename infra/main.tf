data "aws_availability_zones" "available" {
  state = "available"
}

module "network" {
  source = "./modules/network"

  name_prefix           = local.name_prefix
  vpc_cidr              = var.vpc_cidr
  availability_zones    = slice(data.aws_availability_zones.available.names, 0, 2)
  public_subnet_cidrs   = var.public_subnet_cidrs
  private_subnet_cidrs  = var.private_subnet_cidrs
  database_subnet_cidrs = var.database_subnet_cidrs
  single_nat_gateway    = var.single_nat_gateway
  tags                  = local.common_tags
}


module "security" {
  source = "./modules/security"

  name_prefix = local.name_prefix
  vpc_id      = module.network.vpc_id
  tags        = local.common_tags
}

module "alb" {
  source = "./modules/alb"

  name_prefix       = local.name_prefix
  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
  security_group_id = module.security.alb_security_group_id

  # Keep null until you have an ACM certificate.
  certificate_arn = var.acm_certificate_arn

  tags = local.common_tags
}


module "iam" {
  source = "./modules/iam"

  name_prefix         = local.name_prefix
  database_secret_arn = module.database.database_secret_arn
  django_secret_arn   = module.database.django_secret_arn

  tags = local.common_tags
}


module "ecs" {
  source = "./modules/ecs"

  name_prefix = local.name_prefix
  environment = var.environment
  aws_region  = var.aws_region

  # Networking
  private_subnet_ids = module.network.private_subnet_ids

  orders_api_security_group_id = module.security.orders_api_security_group_id
  notify_svc_security_group_id = module.security.notify_svc_security_group_id

  # Load balancer target groups
  orders_api_target_group_arn = module.alb.orders_api_target_group_arn
  notify_svc_target_group_arn = module.alb.notify_svc_target_group_arn

  # IAM roles
  orders_api_execution_role_arn = module.iam.orders_api_execution_role_arn
  notify_svc_execution_role_arn = module.iam.notify_svc_execution_role_arn
  orders_api_task_role_arn      = module.iam.orders_api_task_role_arn
  notify_svc_task_role_arn      = module.iam.notify_svc_task_role_arn

  # Container images
  orders_api_image = var.orders_api_image
  notify_svc_image = var.notify_svc_image

  # Database
  database_endpoint   = module.database.database_endpoint
  database_name       = module.database.database_name
  database_secret_arn = module.database.database_secret_arn

  # Django configuration
  django_secret_arn    = module.database.django_secret_arn
  django_allowed_hosts = var.django_allowed_hosts

  tags = local.common_tags

  orders_api_cpu           = var.orders_api_cpu
  orders_api_memory        = var.orders_api_memory
  notify_svc_cpu           = var.notify_svc_cpu
  notify_svc_memory        = var.notify_svc_memory
  orders_api_desired_count = var.orders_api_desired_count
  notify_svc_desired_count = var.notify_svc_desired_count
  log_retention_days       = var.ecs_log_retention_days
}

module "database" {
  source = "./modules/database"

  name_prefix           = local.name_prefix
  environment           = var.environment
  subnet_ids            = module.network.database_subnet_ids
  security_group_id     = module.security.rds_mysql_security_group_id
  tags                  = local.common_tags
  instance_class        = var.database_instance_class
  multi_az              = var.database_multi_az
  backup_retention_days = var.database_backup_retention_days
}
module "monitoring" {
  source = "./modules/monitoring"

  name_prefix                    = local.name_prefix
  alarm_email                    = var.alarm_email
  alb_arn_suffix                 = module.alb.alb_arn_suffix
  orders_target_group_arn_suffix = module.alb.orders_api_target_group_arn_suffix
  notify_target_group_arn_suffix = module.alb.notify_svc_target_group_arn_suffix
  ecs_cluster_name               = module.ecs.cluster_name
  orders_service_name            = module.ecs.orders_api_service_name
  notify_service_name            = module.ecs.notify_svc_service_name
  tags                           = local.common_tags
}
