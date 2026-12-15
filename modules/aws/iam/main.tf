data "aws_caller_identity" "current" {}

locals {
  approved_regions = ["eu-west-2", "eu-west-1", "eu-central-1"]
  name             = "nwd-${var.business_platform}-${var.environment}-${var.component}"

  # An unconfigured role remains assumable by no real principal.
  trusted_principal_arns = length(var.trusted_principal_arns) > 0 ? var.trusted_principal_arns : ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/__UNCONFIGURED__"]

  aws_trust_statement = {
    Effect = "Allow"
    Principal = {
      AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
    }
    Action = "sts:AssumeRole"
    Condition = {
      ArnEquals = {
        "aws:PrincipalArn" = local.trusted_principal_arns
      }
    }
  }

  oidc_trust_statements = var.oidc_provider_arn == null ? [] : [{
    Effect = "Allow"
    Principal = {
      Federated = var.oidc_provider_arn
    }
    Action = "sts:AssumeRoleWithWebIdentity"
    Condition = {
      StringEquals = {
        "${var.oidc_condition_key}:sub" = var.oidc_subjects
        "${var.oidc_condition_key}:aud" = "sts.amazonaws.com"
      }
    }
  }]

  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = concat([local.aws_trust_statement], local.oidc_trust_statements)
  })
}

data "aws_iam_policy_document" "permissions" {
  count = length(var.policy_statements) > 0 ? 1 : 0

  dynamic "statement" {
    for_each = var.policy_statements
    content {
      sid       = statement.value.sid
      effect    = statement.value.effect
      actions   = statement.value.actions
      resources = statement.value.resources
    }
  }
}

resource "aws_iam_role" "this" {
  name                 = local.name
  assume_role_policy   = local.assume_role_policy
  description          = var.description
  max_session_duration = var.max_session_duration
  permissions_boundary = var.permissions_boundary_arn
  tags                 = local.iam_tags
}

resource "aws_iam_role_policy" "this" {
  count = length(var.policy_statements) > 0 ? 1 : 0

  name   = "${local.name}-inline"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.permissions[0].json
}

locals {
  # IAM tag keys are case-insensitive: Owner and owner are one key there, and IAM rejects the pair. IAM resources get
  # one spelling of each key, the first in sort order (the organisation's CamelCase key). Other resources keep both.
  iam_tags = { for k, v in var.tags : k => v if [for other in keys(var.tags) : other if lower(other) == lower(k)][0] == k }
}
