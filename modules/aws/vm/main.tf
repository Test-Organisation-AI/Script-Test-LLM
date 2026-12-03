data "aws_region" "current" {}

locals {
  resource_name = lower(join("-", compact([
    "nwd",
    var.business_platform,
    var.environment_slug,
    var.component,
  ])))

  backup_retention_days = {
    Bronze = 7
    Silver = 30
    Gold   = 90
  }
}

resource "aws_instance" "this" {
  ami                         = var.golden_ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = var.security_group_ids
  iam_instance_profile        = var.iam_instance_profile
  associate_public_ip_address = false

  monitoring              = true
  disable_api_termination = true
  ebs_optimized           = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    encrypted             = true
    kms_key_id            = var.kms_key_arn
    volume_type           = "gp3"
    volume_size           = var.root_volume_size_gib
    delete_on_termination = false
  }

  tags = merge(var.tags, {
    Name = local.resource_name
  })

  lifecycle {
    precondition {
      condition     = data.aws_region.current.name == var.region
      error_message = "Configure the caller's AWS provider for the same region supplied to var.region."
    }

    precondition {
      condition     = var.environment_slug != "prod" || contains(["Silver", "Gold"], var.service_class)
      error_message = "Production workloads must use the Silver or Gold service class."
    }
  }
}
