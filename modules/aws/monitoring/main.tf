locals {
  # Client convention: nwd-<platform>-<env>[-<component>].
  resource_name = lower(join("-", compact([
    "nwd",
    var.platform,
    replace(lower(var.environment), "/[^a-z0-9-]/", "-"),
    var.component
  ])))

  required_org_tag_keys = [
    "Owner",
    "CostCentre",
    "Environment",
    "Application",
    "BusinessUnit",
    "DataClassification"
  ]

  required_client_tag_keys = [
    "cost-center",
    "owner",
    "environment",
    "business-platform",
    "data-classification",
    "service-class"
  ]

  all_required_tag_keys = concat(local.required_org_tag_keys, local.required_client_tag_keys)
}

resource "aws_kms_key" "logs" {
  description             = "Customer-managed key for ${local.resource_name} CloudWatch Logs"
  enable_key_rotation     = true
  deletion_window_in_days = 30

  tags = merge(var.tags, {
    Name = "${local.resource_name}-logs-key"
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_kms_alias" "logs" {
  name          = "alias/${local.resource_name}-logs"
  target_key_id = aws_kms_key.logs.key_id
}

resource "aws_cloudwatch_log_group" "this" {
  name              = "/${local.resource_name}"
  retention_in_days = 90
  kms_key_id        = aws_kms_key.logs.arn

  tags = merge(var.tags, {
    Name = local.resource_name
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_cloudwatch_log_subscription_filter" "central" {
  name            = "${local.resource_name}-central-logging"
  log_group_name  = aws_cloudwatch_log_group.this.name
  filter_pattern  = ""
  destination_arn = var.central_logging_destination_arn
  role_arn        = var.subscription_role_arn
}
