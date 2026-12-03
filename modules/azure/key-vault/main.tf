locals {
  environment_slug = {
    "Development"       = "dev"
    "Staging / UAT"     = "staging"
    "Production"        = "prod"
    "Test"              = "test"
    "Disaster recovery" = "dr"
  }[var.environment]

  # Follows nwd-<platform>-<env>[-<component>]. The component must be
  # selected to make the Key Vault name globally unique.
  key_vault_name = lower("nwd-${var.platform}-${local.environment_slug}-${var.component}")

  required_tag_keys = [
    "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
    "owner", "cost-center", "environment", "business-platform", "data-classification", "service-class"
  ]

  mandatory_tags = {
    for key in local.required_tag_keys : key => lookup(var.tags, key, "")
  }

  effective_tags = merge(var.tags, local.mandatory_tags)
}

resource "azurerm_key_vault" "this" {
  name                          = local.key_vault_name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  tenant_id                     = var.tenant_id
  sku_name                      = var.sku_name
  soft_delete_retention_days    = 90
  purge_protection_enabled      = true
  enable_rbac_authorization     = true
  public_network_access_enabled = false

  # Public access is disabled and no network bypass is allowed. Provision the
  # private endpoint and private DNS through the caller's network foundation.
  network_acls {
    bypass         = "None"
    default_action = "Deny"
    ip_rules       = []
    virtual_network_subnet_ids = []
  }

  enabled_for_deployment          = false
  enabled_for_disk_encryption     = false
  enabled_for_template_deployment = false

  tags = local.effective_tags

  lifecycle {
    precondition {
      condition     = length(local.key_vault_name) <= 24
      error_message = "The generated Key Vault name must be at most 24 characters. Choose a shorter component."
    }
    precondition {
      condition     = var.environment != "Production" || contains(["Silver", "Gold"], var.service_class)
      error_message = "Production workloads must use the Silver or Gold service class."
    }
    precondition {
      condition = var.tags["Environment"] == var.environment && var.tags["environment"] == lower(var.environment) && var.tags["business-platform"] == var.platform && var.tags["service-class"] == var.service_class
      error_message = "Environment, business-platform, and service-class tag values must match their corresponding module inputs."
    }
    precondition {
      condition     = var.tags["DataClassification"] == var.tags["data-classification"]
      error_message = "DataClassification and data-classification tags must have the same value."
    }
  }
}

resource "azurerm_key_vault_key" "this" {
  name         = var.key_name
  key_vault_id = azurerm_key_vault.this.id
  key_type     = var.sku_name == "Premium" ? "RSA-HSM" : "RSA"
  key_size     = 3072
  key_opts     = ["decrypt", "encrypt", "unwrapKey", "wrapKey"]

  rotation_policy {
    expire_after         = "P365D"
    notify_before_expiry = "P30D"

    automatic {
      time_before_expiry = "P30D"
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "${local.key_vault_name}-audit"
  target_resource_id         = azurerm_key_vault.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "AuditEvent"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
