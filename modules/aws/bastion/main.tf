data "aws_partition" "current" {}

data "aws_vpc" "selected" {
  id      = var.vpc_id
  default = var.vpc_id == null
}

data "aws_subnets" "private" {
  count = var.subnet_ids == null ? 1 : 0

  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.selected.id]
  }

  filter {
    name   = "tag:Tier"
    values = ["Private"]
  }
}

data "aws_ssm_parameter" "al2023_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  resource_name = lower(join("-", [var.client_id, var.platform, var.environment, var.component]))
  selected_subnet_ids = var.subnet_ids == null ? try(data.aws_subnets.private[0].ids, []) : var.subnet_ids
  effective_kms_key_arn = var.kms_key_arn == null ? aws_kms_key.this[0].arn : var.kms_key_arn
  effective_instance_profile = var.instance_profile_name == null ? aws_iam_instance_profile.this[0].name : var.instance_profile_name
  effective_tags = merge(var.tags, {
    Name                = local.resource_name
    "service-class"     = var.service_class
    "business-platform" = var.platform
    "environment"       = var.environment
    "data-classification" = var.data_classification
  })
  backup_retention_days = var.service_class == "Gold" ? 90 : (var.service_class == "Silver" ? 30 : 7)
}

resource "aws_security_group" "this" {
  name        = "${local.resource_name}-sg"
  description = "Private SSM-managed administration host; no inbound access"
  vpc_id      = data.aws_vpc.selected.id

  # HTTPS-only egress supports Systems Manager and other AWS service endpoints.
  # Hub firewall routing and egress controls remain the landing zone's responsibility.
  egress {
    description = "HTTPS egress for Systems Manager and AWS APIs"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = local.effective_tags

  lifecycle {
    precondition {
      condition     = length(local.selected_subnet_ids) > 0
      error_message = "Provide subnet_ids or tag one or more VPC subnets Tier=Private."
    }
  }
}

resource "aws_kms_key" "this" {
  count                   = var.kms_key_arn == null ? 1 : 0
  description             = "Customer-managed encryption key for ${local.resource_name}"
  enable_key_rotation     = true
  deletion_window_in_days = 30

  tags = local.effective_tags
}

resource "aws_kms_alias" "this" {
  count         = var.kms_key_arn == null ? 1 : 0
  name          = "alias/${local.resource_name}"
  target_key_id = aws_kms_key.this[0].key_id
}

resource "aws_iam_role" "this" {
  count = var.instance_profile_name == null ? 1 : 0
  name  = "${local.resource_name}-ssm"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = local.iam_tags
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  count      = var.instance_profile_name == null ? 1 : 0
  role       = aws_iam_role.this[0].name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "this" {
  count = var.instance_profile_name == null ? 1 : 0
  name  = "${local.resource_name}-profile"
  role  = aws_iam_role.this[0].name
  tags  = local.iam_tags
}

resource "aws_cloudwatch_log_group" "sessions" {
  name              = "/acme/bastion/${local.resource_name}/sessions"
  retention_in_days = 90
  kms_key_id        = local.effective_kms_key_arn
  tags              = local.effective_tags
}

# Users must explicitly select this Session Manager document when starting a session.
resource "aws_ssm_document" "session_logging" {
  name            = "${local.resource_name}-session-logging"
  document_type   = "Session"
  document_format = "JSON"
  content = jsonencode({
    schemaVersion = "1.0"
    description   = "Session Manager shell with encrypted CloudWatch session logging"
    sessionType   = "Standard_Stream"
    inputs = {
      cloudWatchLogGroupName      = aws_cloudwatch_log_group.sessions.name
      cloudWatchEncryptionEnabled = true
      idleSessionTimeout          = "20"
      maxSessionDuration          = "60"
      runAsEnabled                = false
    }
  })
  tags = local.effective_tags
}

resource "aws_instance" "this" {
  ami                         = data.aws_ssm_parameter.al2023_ami.value
  instance_type               = var.instance_type
  subnet_id                   = local.selected_subnet_ids[0]
  vpc_security_group_ids      = [aws_security_group.this.id]
  iam_instance_profile        = local.effective_instance_profile
  associate_public_ip_address = false
  monitoring                  = true
  disable_api_termination     = var.service_class != "Bronze"

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }

  root_block_device {
    encrypted             = true
    kms_key_id            = local.effective_kms_key_arn
    volume_type           = "gp3"
    volume_size           = var.root_volume_size_gib
    delete_on_termination = true
  }

  tags = local.effective_tags

  lifecycle {
    precondition {
      condition     = length(local.selected_subnet_ids) > 0
      error_message = "The selected VPC must have a private subnet, or subnet_ids must be supplied."
    }
  }
}

locals {
  # IAM tag keys are case-insensitive: Owner and owner are one key there, and IAM rejects the pair. IAM resources get
  # one spelling of each key, the first in sort order (the organisation's CamelCase key). Other resources keep both.
  iam_tags = { for k, v in local.effective_tags : k => v if [for other in keys(local.effective_tags) : other if lower(other) == lower(k)][0] == k }
}
