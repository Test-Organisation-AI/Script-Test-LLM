locals {
  environment_slug = lower(replace(replace(var.environment, " / ", "-"), " ", "-"))
  component_slug   = lower(replace(var.component, "_", "-"))
  vault_name       = substr("nwd-${var.platform}-${local.environment_slug}-${local.component_slug}", 0, 50)

  retention_days = {
    Bronze = 7
    Silver = 30
    Gold   = 90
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

  diagnostic_log_categories = toset(data.azurerm_monitor_diagnostic_categories.vault.log_category_types)
}

data "azurerm_monitor_diagnostic_categories" "vault" {
  resource_id = azurerm_recovery_services_vault.this.id
}

resource "azurerm_recovery_services_vault" "this" {
  name                = local.vault_name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"

  storage_mode_type            = "ZoneRedundant"
  cross_region_restore_enabled = false
  soft_delete_enabled          = true
  immutability_state           = "Locked"
  public_network_access_enabled = false

  identity {
    type = "SystemAssigned"
  }

  encryption {
    key_id                            = var.key_vault_key_id
    infrastructure_encryption_enabled = true
    use_system_assigned_identity     = true
  }

  tags = var.tags

  lifecycle {
    precondition {
      condition     = length(local.vault_name) >= 2 && length(local.vault_name) <= 50
      error_message = "The generated Recovery Services vault name must be between 2 and 50 characters."
    }
  }
}

resource "azurerm_backup_policy_vm" "this" {
  name                = "${local.vault_name}-daily-${lower(var.service_class)}"
  resource_group_name = var.resource_group_name
  recovery_vault_name = azurerm_recovery_services_vault.this.name
  timezone            = "UTC"

  backup {
    frequency = "Daily"
    time      = var.backup_time_utc
  }

  retention_daily {
    count = local.retention_days[var.service_class]
  }
}

resource "azurerm_backup_protected_vm" "this" {
  resource_group_name = var.resource_group_name
  recovery_vault_name = azurerm_recovery_services_vault.this.name
  source_vm_id        = var.virtual_machine_id
  backup_policy_id    = azurerm_backup_policy_vm.this.id
}

resource "azurerm_monitor_diagnostic_setting" "vault" {
  name                       = "${local.vault_name}-diagnostics"
  target_resource_id         = azurerm_recovery_services_vault.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = local.diagnostic_log_categories
    content {
      category = enabled_log.value
    }
  }
}
