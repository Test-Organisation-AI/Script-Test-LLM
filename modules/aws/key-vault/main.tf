data "aws_region" "current" {}

locals {
  normalized_environment = replace(lower(var.environment), "/[^a-z0-9-]+/", "-")
  normalized_component   = replace(lower(var.component), "/[^a-z0-9-]+/", "-")
  resource_name          = "nwd-${var.platform}-${local.normalized_environment}-${local.normalized_component}"

  required_tag_keys = [
    "Owner",
    "CostCentre",
    "Environment",
    "Application",
    "BusinessUnit",
    "DataClassification",
    "cost-center",
    "owner",
    "environment",
    "business-platform",
    "data-classification",
    "service-class",
  ]

  resource_tags = merge(var.tags, {
    for key in local.required_tag_keys : key => var.tags[key]
  })
}

resource "aws_kms_key" "this" {
  description             = "Customer-managed encryption key for ${local.resource_name}"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  tags                    = local.resource_tags

  lifecycle {
    precondition {
      condition     = data.aws_region.current.name == var.region
      error_message = "The AWS provider region must match var.region."
    }
    precondition {
      condition     = !(var.environment == "Production" && var.service_class == "Bronze")
      error_message = "Production resources must use the Silver or Gold service class."
    }
  }
}

resource "aws_kms_alias" "this" {
  name          = "alias/${local.resource_name}"
  target_key_id = aws_kms_key.this.key_id
}

resource "aws_secretsmanager_secret" "this" {
  name                    = local.resource_name
  description             = var.description
  kms_key_id              = aws_kms_key.this.arn
  recovery_window_in_days = 30
  tags                    = local.resource_tags

  lifecycle {
    precondition {
      condition     = data.aws_region.current.name == var.region
      error_message = "The AWS provider region must match var.region."
    }
    precondition {
      condition     = !(var.environment == "Production" && var.service_class == "Bronze")
      error_message = "Production resources must use the Silver or Gold service class."
    }
  }
}
