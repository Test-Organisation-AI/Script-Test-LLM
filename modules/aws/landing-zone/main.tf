data "aws_organizations_organization" "current" {}

locals {
  environment_slugs = {
    for environment in var.environments : environment => trim(
      replace(lower(environment), "/[^a-z0-9]+/", "-"),
      "-"
    )
  }

  # Account names follow the client convention nwd-<platform>-<env>.
  account_names = {
    for environment, slug in local.environment_slugs : environment => "nwd-${var.platform}-${slug}"
  }

  mandatory_tag_keys = [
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

  effective_tags = merge(var.tags, {
    ClientIdentifier = "nwd"
    Name             = "nwd-${var.platform}-organization"
  })

  region_scp = {
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DenyUnapprovedRegions"
        Effect   = "Deny"
        Action   = "*"
        Resource = "*"
        Condition = {
          StringNotEquals = {
            "aws:RequestedRegion" = var.approved_regions
          }
          ArnNotLike = {
            "aws:PrincipalARN" = "arn:aws:iam::*:role/AWSServiceRoleFor*"
          }
        }
      },
      {
        Sid      = "DenyLeavingOrganization"
        Effect   = "Deny"
        Action   = "organizations:LeaveOrganization"
        Resource = "*"
      }
    ]
  }
}

resource "aws_organizations_organizational_unit" "environment" {
  for_each = toset(var.environments)

  name      = "nwd-${local.environment_slugs[each.key]}"
  parent_id = data.aws_organizations_organization.current.roots[0].id
  tags      = local.effective_tags
}

resource "aws_organizations_policy" "region_guardrail" {
  name        = "nwd-approved-regions"
  description = "Restricts workload actions to ACME Bank approved AWS regions and prevents accounts from leaving the organization."
  type        = "SERVICE_CONTROL_POLICY"
  content     = jsonencode(local.region_scp)
  tags        = local.effective_tags
}

resource "aws_organizations_policy_attachment" "environment_region_guardrail" {
  for_each = aws_organizations_organizational_unit.environment

  policy_id = aws_organizations_policy.region_guardrail.id
  target_id = each.value.id
}
