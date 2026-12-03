locals {
  account_environments = toset([for account in values(var.accounts) : account.environment])

  environment_ou_ids = {
    for environment in local.account_environments : environment => aws_organizations_organizational_unit.environment[environment].id
  }

  resource_tags = merge(var.tags, {})

  account_names = {
    for key, account in var.accounts : key => "nwd-${lower(account.platform)}-${replace(replace(lower(account.environment), " / ", "-"), " ", "-")}"
  }
}

resource "aws_organizations_organization" "this" {
  feature_set          = "ALL"
  enabled_policy_types = ["SERVICE_CONTROL_POLICY"]
}

resource "aws_organizations_organizational_unit" "workloads" {
  name      = "Workloads"
  parent_id = aws_organizations_organization.this.roots[0].id
  tags      = local.resource_tags
}

resource "aws_organizations_organizational_unit" "environment" {
  for_each = local.account_environments

  name      = replace(replace(lower(each.key), " / ", "-"), " ", "-")
  parent_id = aws_organizations_organizational_unit.workloads.id
  tags      = local.resource_tags
}

resource "aws_organizations_account" "this" {
  for_each = var.accounts

  name      = local.account_names[each.key]
  email     = each.value.email
  parent_id = local.environment_ou_ids[each.value.environment]
  role_name = "OrganizationAccountAccessRole"
  tags      = local.resource_tags

  # Account closure is intentionally not part of normal Terraform deletion.
  close_on_deletion = false
}

resource "aws_organizations_policy" "workload_guardrails" {
  name        = "nwd-workload-guardrails"
  description = "Restricts workload accounts to approved AWS regions and protects audit services."
  type        = "SERVICE_CONTROL_POLICY"
  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenyUnapprovedRegions"
        Effect = "Deny"
        NotAction = [
          "account:*", "aws-portal:*", "billing:*", "budgets:*", "cloudfront:*",
          "globalaccelerator:*", "iam:*", "iam-identitycenter:*", "organizations:*",
          "route53:*", "route53domains:*", "shield:*", "sts:*", "support:*", "waf:*",
          "wafv2:*"
        ]
        Resource = "*"
        Condition = {
          StringNotEquals = {
            "aws:RequestedRegion" = ["eu-west-1", "eu-central-1"]
          }
        }
      },
      {
        Sid    = "ProtectAuditServices"
        Effect = "Deny"
        Action = [
          "cloudtrail:DeleteTrail",
          "cloudtrail:StopLogging",
          "config:DeleteConfigurationRecorder",
          "config:DeleteDeliveryChannel",
          "config:StopConfigurationRecorder",
          "guardduty:DeleteDetector"
        ]
        Resource = "*"
      }
    ]
  })
  tags = local.resource_tags
}

resource "aws_organizations_policy_attachment" "workload_guardrails" {
  for_each = local.account_environments

  policy_id = aws_organizations_policy.workload_guardrails.id
  target_id = aws_organizations_organizational_unit.environment[each.key].id
}

resource "aws_cloudtrail" "organization" {
  name                          = "nwd-organization-trail"
  s3_bucket_name                = var.central_log_bucket_name
  kms_key_id                    = var.central_log_kms_key_arn
  is_organization_trail         = true
  is_multi_region_trail         = true
  include_global_service_events = true
  enable_log_file_validation    = true
  enable_logging                = true
  tags                          = local.resource_tags

  depends_on = [aws_organizations_organization.this]
}
