locals {
  client_id = "nwd"

  environments = toset([for account in values(var.accounts) : account.environment])

  account_names = {
    for key, account in var.accounts : key => "${local.client_id}-${account.platform}-${account.environment}"
  }

  mandatory_tag_keys = [
    "Owner",
    "CostCentre",
    "Environment",
    "Application",
    "BusinessUnit",
    "DataClassification",
    "owner",
    "cost-center",
    "environment",
    "business-platform",
    "data-classification",
    "service-class",
  ]

  allowed_cost_centers = [
    "CC-1100", "CC-1200", "CC-2100", "CC-3200",
    "CC-3100", "CC-4100", "CC-4200", "CC-1300",
  ]
}

resource "aws_organizations_organization" "this" {
  feature_set          = "ALL"
  enabled_policy_types = ["SERVICE_CONTROL_POLICY", "TAG_POLICY"]
}

resource "aws_organizations_organizational_unit" "environment" {
  for_each = local.environments

  name      = "${local.client_id}-${each.value}"
  parent_id = aws_organizations_organization.this.roots[0].id
  tags      = var.tags
}

resource "aws_organizations_account" "this" {
  for_each = var.accounts

  name      = local.account_names[each.key]
  email     = each.value.email
  parent_id = aws_organizations_organizational_unit.environment[each.value.environment].id
  role_name = "OrganizationAccountAccessRole"

  tags = merge(var.tags, {
    "Environment"        = each.value.environment
    "environment"        = each.value.environment
    "BusinessUnit"       = each.value.platform
    "business-platform"  = each.value.platform
    "CostCentre"         = each.value.cost_center
    "cost-center"        = each.value.cost_center
    "service-class"      = each.value.service_class
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_cloudtrail" "organization" {
  name                          = "nwd-organization-audit"
  s3_bucket_name                = var.audit_bucket_name
  s3_key_prefix                 = var.audit_s3_key_prefix
  kms_key_id                    = var.audit_kms_key_arn
  is_organization_trail         = true
  is_multi_region_trail         = true
  include_global_service_events = true
  enable_logging                = true
  enable_log_file_validation    = true
  tags                          = var.tags

  depends_on = [aws_organizations_organization.this]
}
