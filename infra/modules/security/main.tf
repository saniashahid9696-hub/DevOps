resource "aws_security_group" "alb" {
  name        = "${var.name_prefix}-alb-sg"
  description = "Allow public HTTP and HTTPS traffic to the ALB."
  vpc_id      = var.vpc_id

  ingress = []
  egress  = []

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-alb-sg"
  })
}

resource "aws_security_group" "orders_api" {
  name        = "${var.name_prefix}-orders-api-sg"
  description = "Allow Orders API traffic only from the ALB."
  vpc_id      = var.vpc_id

  ingress = []
  egress  = []

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-orders-api-sg"
  })
}

resource "aws_security_group" "notify_svc" {
  name        = "${var.name_prefix}-notify-svc-sg"
  description = "Allow Notify service traffic only from the ALB."
  vpc_id      = var.vpc_id

  ingress = []
  egress  = []

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-notify-svc-sg"
  })
}

resource "aws_security_group" "rds_mysql" {
  name        = "${var.name_prefix}-rds-mysql-sg"
  description = "Allow MySQL traffic only from Orders API."
  vpc_id      = var.vpc_id

  ingress = []
  egress  = []

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-rds-mysql-sg"
  })
}

# Public HTTP access to the ALB.
resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow HTTP from the internet."
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

# Public HTTPS access to the ALB.
resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow HTTPS from the internet."
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

# ALB can reach Orders API on port 8000.
resource "aws_vpc_security_group_egress_rule" "alb_orders" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Forward traffic to Orders API."
  referenced_security_group_id = aws_security_group.orders_api.id
  from_port                    = 8000
  to_port                      = 8000
  ip_protocol                  = "tcp"
}

# ALB can reach Notify service on port 3000.
resource "aws_vpc_security_group_egress_rule" "alb_notify" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Forward traffic to Notify service."
  referenced_security_group_id = aws_security_group.notify_svc.id
  from_port                    = 3000
  to_port                      = 3000
  ip_protocol                  = "tcp"
}

# Orders API accepts traffic only from ALB.
resource "aws_vpc_security_group_ingress_rule" "orders_from_alb" {
  security_group_id            = aws_security_group.orders_api.id
  description                  = "Allow Orders API traffic from ALB."
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 8000
  to_port                      = 8000
  ip_protocol                  = "tcp"
}

# Notify service accepts traffic only from ALB.
resource "aws_vpc_security_group_ingress_rule" "notify_from_alb" {
  security_group_id            = aws_security_group.notify_svc.id
  description                  = "Allow Notify traffic from ALB."
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 3000
  to_port                      = 3000
  ip_protocol                  = "tcp"
}

# RDS accepts MySQL connections only from Orders API.
resource "aws_vpc_security_group_ingress_rule" "mysql_from_orders" {
  security_group_id            = aws_security_group.rds_mysql.id
  description                  = "Allow MySQL traffic from Orders API."
  referenced_security_group_id = aws_security_group.orders_api.id
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
}

# ECS workloads need outbound connectivity for ECR,
# CloudWatch Logs, Secrets Manager and application dependencies.
resource "aws_vpc_security_group_egress_rule" "orders_outbound" {
  security_group_id = aws_security_group.orders_api.id
  description       = "Allow outbound application connectivity."
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "notify_outbound" {
  security_group_id = aws_security_group.notify_svc.id
  description       = "Allow outbound application connectivity."
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
