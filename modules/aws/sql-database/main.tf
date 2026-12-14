data "aws_region" "current" {}

data "aws_vpc" "default" {
  count   = (var.subnet_ids == null && var.db_subnet_group_name == null) || (var.security_group_ids == null && var.vpc_id == null) ? 1 : 0
  default = true
}

data "aws_subnets" "default_vpc" {
  count = var.subnet_ids == null && var.db_subnet_group_name == null ? 1 : 0

  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default[0].id]
  }
}

locals {
  required_tag_defaults = {
    Owner              = "unassigned"
    CostCentre         = "CC-1100"
    Environment        = var.environment
    Application        = "unassigned"
    BusinessUnit       = "unassigned"
    DataClassification = "Internal"
    owner              = "unassigned"
    cost-center        = "CC-1100"
    environment        = var.environment
    business-platform  = var.business_platform
    data-classification = "Internal"
    service-class      = var.service_class
  }

  tags = merge(local.required_tag_defaults, var.tags)

  environment_slug = lower(replace(var.environment, "/[^a-zA-Z0-9-]/", "-"))
  database_identifier = substr(
    lower(replace("${var.client_id}-${var.business_platform}-${local.environment_slug}-${var.component}", "/[^a-zA-Z0-9-]/", "-")),
    0,
    63
  )

  effective_subnet_ids = var.subnet_ids != null ? var.subnet_ids : (
    var.db_subnet_group_name == null ? data.aws_subnets.default_vpc[0].ids : []
  )
  effective_vpc_id = var.vpc_id != null ? var.vpc_id : (
    length(data.aws_vpc.default) > 0 ? data.aws_vpc.default[0].id : null
  )
  effective_security_group_ids = var.security_group_ids != null ? var.security_group_ids : [aws_security_group.this[0].id]
  effective_db_subnet_group_name = var.db_subnet_group_name != null ? var.db_subnet_group_name : aws_db_subnet_group.this[0].name
  effective_kms_key_arn = var.kms_key_arn != null ? var.kms_key_arn : aws_kms_key.this[0].arn
  backup_retention_days = var.service_class == "Gold" ? 90 : (var.service_class == "Silver" ? 30 : 7)
}

resource "aws_kms_key" "this" {
  count                   = var.kms_key_arn == null ? 1 : 0
  description             = "Customer-managed RDS encryption key for ${local.database_identifier}"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  tags                    = local.tags
}

resource "aws_kms_alias" "this" {
  count         = var.kms_key_arn == null ? 1 : 0
  name          = "alias/${local.database_identifier}-rds"
  target_key_id = aws_kms_key.this[0].key_id
}

resource "aws_db_subnet_group" "this" {
  count      = var.db_subnet_group_name == null ? 1 : 0
  name       = local.database_identifier
  subnet_ids = local.effective_subnet_ids
  tags       = local.tags

  lifecycle {
    precondition {
      condition     = length(local.effective_subnet_ids) >= 2
      error_message = "Provide at least two subnet IDs in distinct Availability Zones, or use the default VPC subnet fallback."
    }
  }
}

resource "aws_security_group" "this" {
  count       = var.security_group_ids == null ? 1 : 0
  name        = "${local.database_identifier}-db"
  description = "Fail-closed security group for the RDS database; no inbound rules are created."
  vpc_id      = local.effective_vpc_id
  tags        = local.tags

  egress {
    description = "Allow response and required outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  lifecycle {
    precondition {
      condition     = local.effective_vpc_id != null
      error_message = "Set vpc_id or provide security_group_ids when the default VPC is unavailable."
    }
  }
}

resource "aws_db_parameter_group" "this" {
  name        = "${local.database_identifier}-pg16"
  family      = "postgres16"
  description = "TLS and database connection logging settings for ${local.database_identifier}"
  tags        = local.tags

  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "immediate"
  }

  parameter {
    name         = "log_connections"
    value        = "1"
    apply_method = "immediate"
  }

  parameter {
    name         = "log_disconnections"
    value        = "1"
    apply_method = "immediate"
  }

  parameter {
    name         = "log_statement"
    value        = "ddl"
    apply_method = "immediate"
  }
}

resource "aws_cloudwatch_log_group" "postgresql" {
  name              = "/aws/rds/instance/${local.database_identifier}/postgresql"
  retention_in_days = 90
  kms_key_id        = local.effective_kms_key_arn
  tags              = local.tags
}

resource "aws_db_instance" "this" {
  identifier                  = local.database_identifier
  engine                      = "postgres"
  engine_version              = "16"
  instance_class              = var.instance_class
  allocated_storage           = var.allocated_storage
  max_allocated_storage       = var.max_allocated_storage
  storage_type                = "gp3"
  storage_encrypted           = true
  kms_key_id                  = local.effective_kms_key_arn
  db_name                     = var.database_name
  username                    = var.master_username
  manage_master_user_password = true

  iam_database_authentication_enabled = true
  publicly_accessible                 = false
  multi_az                            = var.service_class != "Bronze"
  deletion_protection                 = var.environment == "Production"
  backup_retention_period             = local.backup_retention_days
  copy_tags_to_snapshot               = true
  enabled_cloudwatch_logs_exports     = ["postgresql", "upgrade"]
  auto_minor_version_upgrade          = true
  apply_immediately                  = false
  skip_final_snapshot                = false
  final_snapshot_identifier          = "${local.database_identifier}-final"

  db_subnet_group_name   = local.effective_db_subnet_group_name
  vpc_security_group_ids = local.effective_security_group_ids
  parameter_group_name   = aws_db_parameter_group.this.name

  tags = local.tags

  lifecycle {
    precondition {
      condition     = data.aws_region.current.name == var.region
      error_message = "The caller-configured AWS provider region must match var.region."
    }
  }
}
