resource "aws_ecr_repository" "orders_api" {
  name                 = "${var.project_name}-orders-api"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = merge(var.tags, {
    Name = "${var.project_name}-orders-api"
  })
}

resource "aws_ecr_repository" "notify_svc" {
  name                 = "${var.project_name}-notify-svc"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = merge(var.tags, {
    Name = "${var.project_name}-notify-svc"
  })
}
