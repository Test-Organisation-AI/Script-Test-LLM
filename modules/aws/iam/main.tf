locals {
  environment_slugs = {
    "Development"       = "dev"
    "Staging / UAT"     = "staging"
    "Production"        = "prod"
    "Test"              = "test"
    "Disaster recovery" = "dr"
  }

  environment_slug = local.environment_slugs[var.environment]
  name_parts       = compact(["nwd", var.platform, local.environment_slug, var.component])
  role_name        = join("-", local.name_parts)
  policy_name      = "${local.role_name}-policy"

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

  # Values for mandatory tags are supplied and validated through var.tags.
  # This explicit merge preserves any additional caller-supplied tags.
  mandatory_tags = { for key in local.required_tag_keys : key => var.tags[key] }
  resource_tags  = merge(var.tags, local.mandatory_tags)
}

resource "aws_iam_role" "this" {
  name                 = local.role_name
  path                 = "/nwd/${var.platform}/${local.environment_slug}/"
  assume_role_policy   = var.assume_role_policy
  permissions_boundary = var.permissions_boundary_arn
  max_session_duration = var.max_session_duration_seconds
  force_detach_policies = true
  tags                  = local.resource_tags
}

resource "aws_iam_policy" "this" {
  name        = local.policy_name
  path        = "/nwd/${var.platform}/${local.environment_slug}/"
  description = var.policy_description
  policy      = var.policy_document
  tags        = local.resource_tags
}

resource "aws_iam_role_policy_attachment" "this" {
  role       = aws_iam_role.this.name
  policy_arn = aws_iam_policy.this.arn
}
