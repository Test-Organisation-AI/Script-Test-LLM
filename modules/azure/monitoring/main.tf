locals {
  # Client naming convention: nwd-<platform>-<env>[-<component>].
  environment_slug = replace(lower(var.environment), "/[^a-z0-9-]/", "-")
  component_slug   = replace(lower(var.component), "/[^a-z0-9-]/", "-")
  name_prefix      = "nwd-${var.platform}-${local.environment_slug}"

  # Diagnostic settings do not support tags. This merged map is validated
  # module metadata; apply it to taggable resources in the calling configuration.
  effective_tags = merge(var.tags, {
    Owner             = var.tags["Owner"]
    CostCentre        = var.tags["CostCentre"]
    Environment       = var.tags["Environment"]
    Application       = var.tags["Application"]
    BusinessUnit      = var.tags["BusinessUnit"]
    DataClassification = var.tags["DataClassification"]
  })
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  for_each = var.diagnostic_targets

  name                       = substr("${local.name_prefix}-${local.component_slug}-${each.key}", 0, 80)
  target_resource_id         = each.value.resource_id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = each.value.log_categories
    content {
      category = enabled_log.value
    }
  }

  dynamic "metric" {
    for_each = each.value.metric_categories
    content {
      category = metric.value
      enabled  = true
    }
  }
}
