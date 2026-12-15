data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

locals {
  retention_days = {
    Bronze = 7
    Silver = 30
    Gold   = 90
  }[var.service_class]

  normalized_environment = lower(replace(var.environment, " / ", "-"))
  resource_name           = substr(lower(replace("nwd-${var.business_platform}-${local.normalized_environment}-backup", "/[^a-zA-Z0-9-]/", "-")), 0, 50)
  tags = merge(var.tags, {
    "service-class" = var.service_class
  })
}

resource "aws_kms_key" "backup" {
  description             = "Customer-managed encryption key for ${local.resource_name} AWS Backup vault"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  tags                    = local.tags
}

resource "aws_kms_alias" "backup" {
  name          = "alias/${local.resource_name}"
  target_key_id = aws_kms_key.backup.key_id
}

resource "aws_backup_vault" "this" {
  # Outside Production a destroy also deletes the vault's recovery points (after the vault lock is removed).
  force_destroy = var.environment != "Production"
  name        = local.resource_name
  kms_key_arn = aws_kms_key.backup.arn
  tags        = local.tags
}

resource "aws_backup_vault_lock_configuration" "this" {
  backup_vault_name   = aws_backup_vault.this.name
  min_retention_days  = local.retention_days
  max_retention_days  = 36500
}

resource "aws_iam_role" "backup" {
  name = substr("${local.resource_name}-backup", 0, 64)
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "backup.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = local.iam_tags
}

resource "aws_iam_role_policy_attachment" "backup" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}

resource "aws_iam_role_policy_attachment" "restore" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForRestores"
}

resource "aws_backup_plan" "this" {
  name = local.resource_name
  tags = local.tags

  rule {
    rule_name         = "${local.resource_name}-scheduled"
    target_vault_name = aws_backup_vault.this.name
    schedule          = var.backup_schedule
    start_window      = 60
    completion_window = 180

    lifecycle {
      delete_after = local.retention_days
    }

    dynamic "copy_action" {
      for_each = var.cross_account_vault_arn == null ? [] : [var.cross_account_vault_arn]
      content {
        destination_vault_arn = copy_action.value
        lifecycle {
          delete_after = local.retention_days
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = data.aws_region.current.name == var.region
      error_message = "The caller-configured AWS provider region must match var.region."
    }
  }
}

resource "aws_backup_selection" "this" {
  name         = "${local.resource_name}-selection"
  plan_id      = aws_backup_plan.this.id
  iam_role_arn = aws_iam_role.backup.arn

  selection_tag {
    type  = "STRINGEQUALS"
    key   = "service-class"
    value = var.service_class
  }
}

locals {
  # IAM tag keys are case-insensitive: Owner and owner are one key there, and IAM rejects the pair. IAM resources get
  # one spelling of each key, the first in sort order (the organisation's CamelCase key). Other resources keep both.
  iam_tags = { for k, v in local.tags : k => v if [for other in keys(local.tags) : other if lower(other) == lower(k)][0] == k }
}
