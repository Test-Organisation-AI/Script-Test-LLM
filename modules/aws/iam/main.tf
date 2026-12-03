locals {
  environment_slug = lower(replace(replace(var.environment, " / ", "-"), " ", "-"))
  role_name        = "nwd-${var.platform}-${local.environment_slug}-${var.component}"
  policy_name      = "${local.role_name}-policy"

  platform_cost_centers = {
    fin = "CC-1100"
    hr  = "CC-1200"
    eng = "CC-2100"
    mfg = "CC-3200"
    ops = "CC-3100"
    prc = "CC-4100"
    cus = "CC-4200"
    ent = "CC-1300"
  }
}

resource "aws_iam_role" "this" {
  name                 = local.role_name
  path                 = "/nwd/${var.platform}/${local.environment_slug}/"
  assume_role_policy   = var.assume_role_policy_json
  max_session_duration = var.max_session_duration_seconds
  permissions_boundary = var.permissions_boundary_arn
  tags                 = var.tags

  lifecycle {
    precondition {
      condition     = length(local.role_name) <= 64
      error_message = "The generated IAM role name must be no longer than 64 characters."
    }

    precondition {
      condition     = var.environment != "Production" || contains(["Silver", "Gold"], var.service_class)
      error_message = "Production roles must use the Silver or Gold service class."
    }

    precondition {
      condition     = var.tags["service-class"] == var.service_class
      error_message = "The service-class tag must match the service_class input."
    }

    precondition {
      condition     = var.tags["cost-center"] == local.platform_cost_centers[var.platform] && var.tags["CostCentre"] == local.platform_cost_centers[var.platform]
      error_message = "Both cost-center and CostCentre tags must match the approved cost center for the selected platform."
    }
  }
}

resource "aws_iam_policy" "this" {
  count = var.permissions_policy_json == null ? 0 : 1

  name        = local.policy_name
  path        = "/nwd/${var.platform}/${local.environment_slug}/"
  description = "Optional permissions policy for ${local.role_name}."
  policy      = var.permissions_policy_json
  tags        = var.tags
}

resource "aws_iam_role_policy_attachment" "this" {
  count = var.permissions_policy_json == null ? 0 : 1

  role       = aws_iam_role.this.name
  policy_arn = aws_iam_policy.this[0].arn
}
