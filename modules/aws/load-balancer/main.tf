locals {
  name = "nwd-${var.platform}-${var.environment}-${var.component}"
  target_group_name = "${substr(local.name, 0, 29)}-tg"

  platform_cost_centres = {
    fin = "CC-1100"
    hr  = "CC-1200"
    eng = "CC-2100"
    mfg = "CC-3200"
    ops = "CC-3100"
    prc = "CC-4100"
    cus = "CC-4200"
    ent = "CC-1300"
  }
}

resource "aws_security_group" "this" {
  name        = "${local.name}-alb-sg"
  description = "Ingress to ${local.name} ALB; egress only to its configured target security group"
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = var.ingress_cidrs
    content {
      description = "HTTPS ingress"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
    }
  }

  egress {
    description     = "HTTPS to application targets"
    from_port       = var.target_port
    to_port         = var.target_port
    protocol        = "tcp"
    security_groups = [var.target_security_group_id]
  }

  tags = var.tags
}

resource "aws_lb" "this" {
  name                       = local.name
  internal                   = var.internal
  load_balancer_type         = "application"
  security_groups            = [aws_security_group.this.id]
  subnets                    = var.subnet_ids
  enable_deletion_protection = true
  drop_invalid_header_fields = true
  desync_mitigation_mode     = "strictest"

  access_logs {
    enabled = true
    bucket  = var.access_logs_bucket_name
    prefix  = var.access_logs_prefix
  }

  tags = var.tags
}

resource "aws_lb_target_group" "this" {
  name        = local.target_group_name
  port        = var.target_port
  protocol    = "HTTPS"
  target_type = var.target_type
  vpc_id      = var.vpc_id

  health_check {
    enabled             = true
    protocol            = "HTTPS"
    path                = var.health_check_path
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 3
    unhealthy_threshold = 3
  }

  tags = var.tags
}

resource "aws_lb_listener" "https" {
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
  count        = var.internal ? 0 : 1
  resource_arn = aws_lb.this.arn
  web_acl_arn  = var.web_acl_arn
}
