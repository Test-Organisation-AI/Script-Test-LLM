locals {
  retention_days = {
    Bronze = 7
    Silver = 30
    Gold   = 90
  }[var.service_class]

  backup_schedule = var.service_class == "Bronze" ? "cron(0 3 * * ? *)" : "cron(0 * * * ? *)"
  restore_test_schedule = var.service_class == "Gold" ? "cron(0 5 1 * ? *)" : "cron(0 5 1 */3 ? *)"
  environment_slug = lower(replace(replace(var.environment, " / ", "-"), " ", "-"))
  resource_name = "nwd-${var.business_platform}-${local.environment_slug}-${var.name_component}"
  resource_tags = merge(var.tags, {})
}

resource "aws_backup_vault" "this" {
  name        = local.resource_name
  kms_key_arn = var.kms_key_arn
  tags        = local.resource_tags

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_backup_vault_lock_configuration" "this" {
  backup_vault_name = aws_backup_vault.this.name
  min_retention_days = local.retention_days
  max_retention_days = 3650

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_backup_plan" "this" {
  name = local.resource_name
  tags = local.resource_tags

  rule {
    rule_name         = "${local.resource_name}-scheduled"
    target_vault_name = aws_backup_vault.this.name
    schedule          = local.backup_schedule

    lifecycle {
      delete_after = local.retention_days
    }

    copy_action {
      destination_vault_arn = var.destination_vault_arn

      lifecycle {
        delete_after = local.retention_days
      }
    }
  }
}

resource "aws_backup_selection" "this" {
  name         = "${local.resource_name}-selection"
  plan_id      = aws_backup_plan.this.id
  iam_role_arn = var.backup_service_role_arn

  selection_tag {
    type  = "STRINGEQUALS"
    key   = "service-class"
    value = var.service_class
  }

  lifecycle {
    precondition {
      condition     = try(var.tags["service-class"] == var.service_class, false)
      error_message = "The service-class tag must match service_class."
    }
  }
}

resource "aws_backup_restore_testing_plan" "this" {
  name                    = "${local.resource_name}-restore-test"
  schedule_expression     = local.restore_test_schedule
  start_window_hours      = 2
  completion_window_hours = 8

  recovery_point_selection {
    algorithm             = "LATEST_WITHIN_WINDOW"
    include_vaults        = [aws_backup_vault.this.arn]
    recovery_point_types  = ["SNAPSHOT"]
    selection_window_days = 7
  }

  tags = local.resource_tags
}

resource "aws_backup_restore_testing_selection" "this" {
  name                      = "${local.resource_name}-restore-selection"
  plan_name                 = aws_backup_restore_testing_plan.this.name
  protected_resource_type   = var.restore_test_resource_type
  protected_resource_arns   = var.restore_test_resource_arns
  iam_role_arn              = var.restore_testing_role_arn
}

resource "aws_backup_vault_notifications" "this" {
  backup_vault_name   = aws_backup_vault.this.name
  sns_topic_arn       = var.notification_topic_arn
  backup_vault_events = ["BACKUP_JOB_FAILED", "COPY_JOB_FAILED", "RESTORE_JOB_FAILED"]
}
