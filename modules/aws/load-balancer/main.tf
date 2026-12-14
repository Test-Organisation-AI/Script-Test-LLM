data "aws_region" "current" {}

data "aws_vpc" "default" {
  count   = var.vpc_id == null ? 1 : 0
  default = true
}

locals {
  vpc_id = var.vpc_id != null ? var.vpc_id : data.aws_vpc.default[0].id

  selected_subnet_ids = var.subnet_ids != null ? var.subnet_ids : data.aws_subnets.selected[0].ids

  normalized_environment = trim(replace(lower(var.environment), "/[^a-z0-9-]/", "-"), "-")
  load_balancer_name     = substr("nwd-${var.platform}-${local.normalized_environment}-${var.component}", 0, 32)

  effective_tags = merge(var.tags, {
    "service-class" = var.service_class
  })
}

data "aws_subnets" "selected" {
  count = var.subnet_ids == null ? 1 : 0

  filter {
    name   = "vpc-id"
    values = [local.vpc_id]
  }
}

resource "aws_security_group" "this" {
  name_prefix = "${substr(local.load_balancer_name, 0, 20)}-"
  description = "Security group for ${local.load_balancer_name}"
  vpc_id      = local.vpc_id

  egress {
    description = "Allow load balancer traffic to registered targets"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = local.effective_tags

  lifecycle {
    precondition {
      condition     = length(local.selected_subnet_ids) >= 2
      error_message = "The load balancer requires subnets in at least two Availability Zones. Supply at least two subnet IDs or use a VPC with at least two subnets."
    }
    precondition {
      condition     = var.region == data.aws_region.current.name
      error_message = "The region input must match the AWS provider's configured region."
    }
  }
}

resource "aws_vpc_security_group_ingress_rule" "cidr_https" {
  for_each = toset(var.ingress_cidr_blocks)

  security_group_id = aws_security_group.this.id
  description       = "HTTPS ingress from approved CIDR ${each.value}"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = each.value
}

resource "aws_vpc_security_group_ingress_rule" "security_group_https" {
  for_each = toset(var.ingress_security_group_ids)

  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = each.value
  description                  = "HTTPS ingress from approved security group"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

resource "aws_lb" "this" {
  name                       = local.load_balancer_name
  internal                   = var.internal
  load_balancer_type         = "application"
  subnets                    = local.selected_subnet_ids
  security_groups            = [aws_security_group.this.id]
  enable_deletion_protection = contains(["Silver", "Gold"], var.service_class)
  enable_cross_zone_load_balancing = true
  drop_invalid_header_fields      = true
  enable_http2                    = true

  dynamic "access_logs" {
    for_each = var.log_bucket_name == null ? [] : [var.log_bucket_name]
    content {
      enabled = true
      bucket  = access_logs.value
      prefix  = var.log_bucket_prefix
    }
  }

  tags = local.effective_tags

  lifecycle {
    precondition {
      condition     = length(local.selected_subnet_ids) >= 2
      error_message = "The load balancer requires subnets in at least two Availability Zones."
    }
    precondition {
      condition     = var.region == data.aws_region.current.name
      error_message = "The region input must match the AWS provider's configured region."
    }
  }
}

resource "aws_lb_target_group" "this" {
  name        = substr("${local.load_balancer_name}-tg", 0, 32)
  port        = var.target_port
  protocol    = "HTTPS"
  target_type = var.target_type
  vpc_id      = local.vpc_id

  health_check {
    enabled             = true
    protocol            = "HTTPS"
    port                = "traffic-port"
    path                = var.health_check_path
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 3
    unhealthy_threshold = 3
  }

  tags = local.effective_tags
}

resource "aws_lb_listener" "https" {
  count = var.certificate_arn == null ? 0 : 1

  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  certificate_arn   = var.certificate_arn
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }
}

resource "aws_wafv2_web_acl_association" "this" {
  count = var.internal ? 0 : 1

  resource_arn = aws_lb.this.arn
  web_acl_arn  = var.waf_web_acl_arn
}
