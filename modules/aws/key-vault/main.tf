data "aws_region" "current" {}

locals {
  environment_slug = {
    "Development"        = "dev"
    "Staging / UAT"      = "uat"
    "Production"         = "prod"
    "Test"               = "test"
    "Disaster recovery"  = "dr"
  }[var.environment]

  resource_name = "nwd-${var.business_platform}-${local.environment_slug}-${var.component}"
  key_alias     = "alias/${local.resource_name}"
  tags          = var.tags

  backup_retention_days = {
    Bronze = 7
    Silver = 30
    Gold   = 90
  }[var.service_class]
}

resource "aws_kms_key" "this" {
  description             = "Customer-managed key for ${local.resource_name}"
  key_usage               = "ENCRYPT_DECRYPT"
  customer_master_key_spec = "SYMMETRIC_DEFAULT"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  tags                    = local.tags

  lifecycle {
    precondition {
      condition     = data.aws_region.current.name == var.region
      error_message = "The AWS provider region must match the validated region input."
    }
  }
}

resource "aws_kms_alias" "this" {
  name          = local.key_alias
  target_key_id = aws_kms_key.this.key_id
}

resource "aws_secretsmanager_secret" "this" {
  name                    = local.resource_name
  description             = "Secret container managed by Terraform; secret values are managed separately."
  kms_key_id              = aws_kms_key.this.arn
  # Outside Production a destroyed secret is deleted at once, so a redeploy can reuse its name.
  recovery_window_in_days = var.environment == "Production" ? 30 : 0
  tags                    = local.tags

  lifecycle {
    precondition {
      condition     = data.aws_region.current.name == var.region
      error_message = "The AWS provider region must match the validated region input."
    }
  }
}
