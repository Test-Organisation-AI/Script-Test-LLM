data "aws_region" "current" {}

locals {
  name = "nwd-${var.platform}-${var.environment}-bastion"

  backup_retention_days = {
    Bronze = 7
    Silver = 30
    Gold   = 90
  }

  business_platform_cost_centres = {
    fin = "CC-1100"
    hr  = "CC-1200"
    eng = "CC-2100"
    mfg = "CC-3200"
    ops = "CC-3100"
    prc = "CC-4100"
    cus = "CC-4200"
    ent = "CC-1300"
  }

  effective_tags = merge(var.tags, {
    Name                  = local.name
    ClientIdentifier      = "nwd"
    "backup-retention-days" = tostring(local.backup_retention_days[var.service_class])
  })
}

resource "aws_security_group" "this" {
  name        = "${local.name}-access"
  description = "Private bastion access restricted to approved security groups"
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = toset(var.source_security_group_ids)
    content {
      description     = "SSH from approved administrative security group"
      from_port       = 22
      to_port         = 22
      protocol        = "tcp"
      security_groups = [ingress.value]
    }
  }

  egress {
    description = "HTTPS egress to approved internal endpoints or central egress"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = var.egress_cidr_blocks
  }

  tags = local.effective_tags
}

resource "aws_cloudwatch_log_group" "this" {
  name              = "/acme/${local.name}"
  retention_in_days = 90
  kms_key_id        = var.kms_key_arn
  tags              = local.effective_tags
}

resource "aws_instance" "this" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.this.id]
  iam_instance_profile        = var.instance_profile_name
  associate_public_ip_address = false
  monitoring                  = true
  ebs_optimized               = true
  disable_api_termination     = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }

  root_block_device {
    encrypted   = true
    kms_key_id  = var.kms_key_arn
    volume_type = "gp3"
  }

  lifecycle {
    precondition {
      condition     = data.aws_region.current.name == var.region
      error_message = "The configured AWS provider region must match the validated region input."
    }

    precondition {
      condition     = var.environment != "prod" || contains(["Silver", "Gold"], var.service_class)
      error_message = "Production bastions must use the Silver or Gold service class."
    }

    precondition {
      condition     = try(var.tags["CostCentre"], "") == local.business_platform_cost_centres[var.platform] && try(var.tags["cost-center"], "") == local.business_platform_cost_centres[var.platform]
      error_message = "CostCentre and cost-center tags must match the approved cost centre for the selected business platform."
    }
  }

  tags = local.effective_tags
}
