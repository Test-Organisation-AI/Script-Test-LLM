locals {
  environment_slug = trim(replace(lower(var.environment), "/[^a-z0-9]+/", "-"), "-")
  resource_name    = "${var.client_identifier}-${var.platform}-${local.environment_slug}-${var.component}"

  service_class_zones = {
    Bronze = 1
    Silver = 2
    Gold   = 3
  }

  service_class_backup_retention_days = {
    Bronze = 7
    Silver = 30
    Gold   = 90
  }

  applied_tags = merge(var.tags, {
    "cost-center"        = var.tags["CostCentre"]
    "owner"              = var.tags["Owner"]
    "environment"        = var.tags["Environment"]
    "business-platform"  = var.tags["BusinessUnit"]
    "data-classification" = var.tags["DataClassification"]
    "service-class"      = var.service_class
  })
}

resource "azurerm_bastion_host" "this" {
  name                = local.resource_name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"
  scale_units         = var.scale_units
  ip_connectivity_enabled = !var.private_only
  zones               = slice(var.availability_zones, 0, local.service_class_zones[var.service_class])
  tags                = local.applied_tags

  ip_configuration {
    name                 = "configuration"
    subnet_id            = var.subnet_id
    public_ip_address_id = var.private_only ? null : var.public_ip_address_id
  }

  lifecycle {
    precondition {
      condition     = length(local.resource_name) <= 80
      error_message = "The generated Bastion name must not exceed 80 characters. Shorten platform, environment, or component."
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "${local.resource_name}-diagnostics"
  target_resource_id         = azurerm_bastion_host.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "BastionAuditLogs"
  }
}

resource "azurerm_management_lock" "this" {
  count      = contains(["Silver", "Gold"], var.service_class) ? 1 : 0
  name       = "${local.resource_name}-deletion-lock"
  scope      = azurerm_bastion_host.this.id
  lock_level = "CanNotDelete"
  notes      = "Deletion protection for the ${var.service_class} service class."
}
