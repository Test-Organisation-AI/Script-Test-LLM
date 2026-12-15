data "aws_region" "current" {}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default_vpc" {
  filter {
    name   = "vpc-id"
    values = [local.vpc_id]
  }
}

data "aws_ssm_parameter" "al2023_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  approved_regions = ["eu-west-2", "eu-west-1", "eu-central-1"]
  vpc_id           = var.vpc_id != null ? var.vpc_id : data.aws_vpc.default.id
  subnet_id        = var.subnet_id != null ? var.subnet_id : data.aws_subnets.default_vpc.ids[0]
  ami_id           = var.ami_id != null ? var.ami_id : data.aws_ssm_parameter.al2023_ami.value

  name = lower(substr(
    "nwd-${var.business_platform}-${var.environment}-${var.component}",
    0,
    63
  ))

  required_tag_defaults = {
    Owner             = "unassigned"
    CostCentre        = "CC-1100"
    Environment       = var.environment
    Application       = "unassigned"
    BusinessUnit      = "unassigned"
    DataClassification = "Internal"
    "cost-center"     = "CC-1100"
    "owner"           = "unassigned"
    "environment"     = var.environment
    "business-platform" = var.business_platform
    "data-classification" = "Internal"
    "service-class"   = var.service_class
  }

  resource_tags = merge(local.required_tag_defaults, var.tags, {
    Name = local.name
  })

  backup_retention_days = {
    Bronze = 7
    Silver = 30
    Gold   = 90
  }[var.service_class]
}

resource "aws_kms_key" "ebs" {
  description             = "EBS encryption key for ${local.name}"
  deletion_window_in_days = 30
  enable_key_rotation     = true
  tags                    = local.resource_tags

  lifecycle {
    precondition {
      condition     = data.aws_region.current.name == var.region
      error_message = "The caller-configured AWS provider region must match var.region."
    }
  }
}

resource "aws_kms_alias" "ebs" {
  name          = "alias/${local.name}-ebs"
  target_key_id = aws_kms_key.ebs.key_id
}

resource "aws_security_group" "this" {
  name        = "${local.name}-sg"
  description = "Private-by-default security group for ${local.name}; no ingress rules."
  vpc_id      = local.vpc_id
  tags        = local.resource_tags

  # Route-level egress controls belong to the landing-zone network firewall.
  egress {
    description = "Egress is routed and inspected by the landing-zone network controls."
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_iam_role" "instance" {
  name = "${local.name}-instance"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = local.iam_tags
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.instance.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "this" {
  name = "${local.name}-instance"
  role = aws_iam_role.instance.name
  tags = local.iam_tags
}

resource "aws_instance" "this" {
  ami                         = local.ami_id
  instance_type               = var.instance_type
  subnet_id                   = local.subnet_id
  vpc_security_group_ids      = [aws_security_group.this.id]
  iam_instance_profile        = var.instance_profile_name != null ? var.instance_profile_name : aws_iam_instance_profile.this.name
  associate_public_ip_address = false
  monitoring                  = true
  user_data                   = var.user_data
  user_data_replace_on_change = true

  disable_api_termination = var.deletion_protection

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }

  root_block_device {
    encrypted             = true
    kms_key_id            = var.kms_key_arn != null ? var.kms_key_arn : aws_kms_key.ebs.arn
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    delete_on_termination = true
    tags                  = local.resource_tags
  }

  tags = local.resource_tags

  lifecycle {
    precondition {
      condition     = data.aws_region.current.name == var.region
      error_message = "The caller-configured AWS provider region must match var.region."
    }
    precondition {
      condition     = length(data.aws_subnets.default_vpc.ids) > 0 || var.subnet_id != null
      error_message = "Supply subnet_id or deploy into an AWS account with a default VPC containing a subnet."
    }
  }
}

locals {
  # IAM tag keys are case-insensitive: Owner and owner are one key there, and IAM rejects the pair. IAM resources get
  # one spelling of each key, the first in sort order (the organisation's CamelCase key). Other resources keep both.
  iam_tags = { for k, v in local.resource_tags : k => v if [for other in keys(local.resource_tags) : other if lower(other) == lower(k)][0] == k }
}
