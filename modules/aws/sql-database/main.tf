data "aws_region" "current" {}

data "aws_kms_key" "database" {
  key_id = var.kms_key_id
}

locals {
  environment_slug = {
    "Development"       = "development"
    "Staging / UAT"     = "staging"
    "Production"        = "production"
    "Test"              = "test"
    "Disaster recovery" = "dr"
  }[var.environment]

  db_identifier = lower("nwd-${var.platform}-${local.environment_slug}-${var.component}")
  parameter_group_name = substr("${local.db_identifier}-pg", 0, 255)

  retention_days = {
    Bronze = 7
    Silver = 30
    Gold   = 90
  }[var.service_class]

  # RDS automated-backup retention is limited to 35 days. AWS Backup below
  # provides the full service-class retention, including Gold's 90 days.
  rds_pitr_retention_days = min(local.retention_days, 35)

  mandatory_tags = { for key in [
    "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
    "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
  ] : key => var.tags[key] }

  resource_tags = merge(var.tags, local.mandatory_tags)
}

resource "aws_db_parameter_group" "this" {
  name        = local.parameter_group_name
  family      = "postgres${split(".", var.engine_version)[0]}"
  description = "TLS enforcement and audit logging for ${local.db_identifier}"

  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "pending-reboot"
  }

  parameter {
    name         = "shared_preload_libraries"
    value        = "pgaudit"
    apply_method = "pending-reboot"
  }

  parameter {
    name         = "pgaudit.log"
    value        = "all"
    apply_method = "immediate"
  }

  tags = local.resource_tags
}

resource "aws_cloudwatch_log_group" "postgresql" {
  name              = "/aws/rds/instance/${local.db_identifier}/postgresql"
  retention_in_days = 90
  kms_key_id        = data.aws_kms_key.database.arn
  tags              = local.resource_tags
}

resource "aws_db_instance" "this" {
  identifier     = local.db_identifier
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  db_name  = var.database_name
  username = var.master_username

  # RDS generates and manages the master password in Secrets Manager.
  manage_master_user_password = true
  iam_database_authentication_enabled = true

  allocated_storage     = var.allocated_storage_gib
  max_allocated_storage = var.max_allocated_storage_gib
  storage_type          = "gp3"
  storage_encrypted     = true
  kms_key_id            = data.aws_kms_key.database.arn

  db_subnet_group_name   = var.db_subnet_group_name
  vpc_security_group_ids = var.vpc_security_group_ids
  publicly_accessible    = false

  multi_az               = var.service_class == "Gold"
  backup_retention_period = local.rds_pitr_retention_days
  backup_window           = var.backup_window
  maintenance_window      = var.maintenance_window
  copy_tags_to_snapshot   = true

  deletion_protection = var.environment == "Production"
  skip_final_snapshot = false
  final_snapshot_identifier = "${local.db_identifier}-final"

  auto_minor_version_upgrade = true
  apply_immediately          = false
  parameter_group_name       = aws_db_parameter_group.this.name
  enabled_cloudwatch_logs_exports = ["postgresql"]

  tags = local.resource_tags

  lifecycle {
    precondition {
      condition     = data.aws_region.current.name == var.region
      error_message = "The caller's AWS provider region must match var.region."
    }
  }

  depends_on = [aws_cloudwatch_log_group.postgresql]
}

resource "aws_backup_plan" "this" {
  name = "${local.db_identifier}-backup"

  rule {
    rule_name         = "${var.service_class}-daily"
    target_vault_name = var.backup_vault_name
    schedule          = var.backup_schedule
    start_window      = 60
    completion_window = 180

    lifecycle {
      delete_after = local.retention_days
    }

    copy_action {
      destination_vault_arn = var.immutable_backup_vault_arn
      lifecycle {
        delete_after = local.retention_days
      }
    }
  }

  tags = local.resource_tags
}

resource "aws_backup_selection" "this" {
  name         = "${local.db_identifier}-selection"
  plan_id      = aws_backup_plan.this.id
  iam_role_arn = var.backup_role_arn

  resources = [aws_db_instance.this.arn]
}
