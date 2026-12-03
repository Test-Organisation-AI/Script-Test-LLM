locals {
  environment_tokens = {
    Development        = "dev"
    Test               = "test"
    "Staging / UAT"    = "uat"
    Production         = "prod"
    "Disaster recovery" = "dr"
  }

  db_identifier = lower("nwd-${var.business_platform}-${local.environment_tokens[var.environment]}-${var.component}")

  backup_retention_days = {
    Bronze = 7
    Silver = 30
    Gold   = 90
  }

  # RDS automated-backup retention is limited to 35 days. AWS Backup below
  # provides the full class retention, including Gold's 90 days.
  rds_backup_retention_days = min(local.backup_retention_days[var.service_class], 35)

  generated_tags = {
    Name           = local.db_identifier
    "service-class" = var.service_class
  }

  log_group_names = toset([
    "/aws/rds/instance/${local.db_identifier}/postgresql",
    "/aws/rds/instance/${local.db_identifier}/upgrade"
  ])
}

resource "aws_db_subnet_group" "this" {
  name       = "${local.db_identifier}-subnets"
  subnet_ids = var.private_subnet_ids
  tags       = merge(var.tags, local.generated_tags)
}

resource "aws_db_parameter_group" "this" {
  name   = "${local.db_identifier}-pg"
  family = var.parameter_group_family

  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "pending-reboot"
  }

  tags = merge(var.tags, local.generated_tags)
}

resource "aws_cloudwatch_log_group" "this" {
  for_each          = local.log_group_names
  name              = each.value
  retention_in_days = 90
  kms_key_id        = var.kms_key_arn
  tags              = merge(var.tags, local.generated_tags)
}

resource "aws_db_instance" "this" {
  identifier                          = local.db_identifier
  engine                              = "postgres"
  engine_version                      = var.engine_version
  instance_class                      = var.instance_class
  db_name                             = var.database_name
  username                            = var.master_username
  manage_master_user_password         = true
  iam_database_authentication_enabled = true

  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true
  kms_key_id            = var.kms_key_arn

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = var.vpc_security_group_ids
  publicly_accessible    = false
  parameter_group_name   = aws_db_parameter_group.this.name

  multi_az                   = var.service_class != "Bronze"
  backup_retention_period    = local.rds_backup_retention_days
  backup_window              = var.backup_window
  maintenance_window         = var.maintenance_window
  auto_minor_version_upgrade = true
  copy_tags_to_snapshot      = true
  deletion_protection        = var.environment == "Production"
  skip_final_snapshot        = false
  final_snapshot_identifier  = "${local.db_identifier}-final"

  enabled_cloudwatch_logs_exports = ["postgresql", "upgrade"]
  monitoring_interval             = var.monitoring_interval
  monitoring_role_arn             = var.monitoring_interval == 0 ? null : var.monitoring_role_arn

  performance_insights_enabled          = true
  performance_insights_kms_key_id       = var.kms_key_arn
  performance_insights_retention_period = 7

  tags = merge(var.tags, local.generated_tags)

  depends_on = [aws_cloudwatch_log_group.this]
}

resource "aws_backup_plan" "this" {
  name = "${local.db_identifier}-backup"

  rule {
    rule_name         = "${var.service_class}-daily"
    target_vault_name = var.backup_vault_name
    schedule          = var.backup_schedule
    start_window      = 60
    completion_window = 360

    lifecycle {
      delete_after = local.backup_retention_days[var.service_class]
    }

    copy_action {
      destination_vault_arn = var.immutable_copy_vault_arn

      lifecycle {
        delete_after = local.backup_retention_days[var.service_class]
      }
    }
  }

  tags = merge(var.tags, local.generated_tags)
}

resource "aws_backup_selection" "this" {
  name         = "${local.db_identifier}-selection"
  plan_id      = aws_backup_plan.this.id
  iam_role_arn = var.backup_role_arn

  resources = [aws_db_instance.this.arn]
}
