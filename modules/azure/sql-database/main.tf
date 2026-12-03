locals {
  # Client naming standard: nwd-<platform>-<env>[-<component>].
  server_name   = substr("nwd-${var.business_platform}-${var.environment}-sql", 0, 63)
  database_name = substr("nwd-${var.business_platform}-${var.environment}-${var.component}", 0, 128)
  retention_days = {
    Bronze = 7
    Silver = 30
    Gold   = 90
  }
  diagnostic_categories = [
    "SQLSecurityAuditEvents",
    "Errors",
    "DatabaseWaitStatistics",
    "Timeouts",
    "Blocks",
    "Deadlocks",
    "QueryStoreRuntimeStatistics",
    "QueryStoreWaitStatistics",
    "AutomaticTuning",
  ]
}

resource "azurerm_mssql_server" "this" {
  name                          = local.server_name
  resource_group_name           = var.resource_group_name
  location                      = var.location
  version                       = "12.0"
  minimum_tls_version           = "1.2"
  public_network_access_enabled = false
  administrator_login           = var.entra_admin_login_username

  azuread_administrator {
    login_username              = var.entra_admin_login_username
    object_id                   = var.entra_admin_object_id
    tenant_id                   = var.tenant_id
    azuread_authentication_only = true
  }

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

resource "azurerm_mssql_database" "this" {
  name                        = local.database_name
  server_id                   = azurerm_mssql_server.this.id
  sku_name                    = var.sku_name
  zone_redundant               = var.service_class == "Gold"
  transparent_data_encryption_enabled = true
  short_term_retention_policy {
    retention_days = local.retention_days[var.service_class]
  }

  tags = var.tags
}

# Customer-managed TDE key. The Key Vault and key are owned and governed externally.
resource "azurerm_mssql_server_transparent_data_encryption" "this" {
  server_id        = azurerm_mssql_server.this.id
  key_vault_key_id = var.customer_managed_key_id
  auto_rotation_enabled = true
}

resource "azurerm_private_endpoint" "this" {
  name                = "${local.server_name}-pe"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "${local.server_name}-psc"
    private_connection_resource_id = azurerm_mssql_server.this.id
    subresource_names              = ["sqlServer"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.private_dns_zone_id]
  }

  tags = var.tags
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "${local.server_name}-diagnostics"
  target_resource_id         = azurerm_mssql_database.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = toset(local.diagnostic_categories)
    content {
      category = enabled_log.value
    }
  }

  enabled_metric {
    category = "AllMetrics"
  }
}

# A management lock adds a control-plane guard against accidental deletion in production.
resource "azurerm_management_lock" "production_database" {
  count      = var.environment == "prod" ? 1 : 0
  name       = "${local.database_name}-cannot-delete"
  scope      = azurerm_mssql_database.this.id
  lock_level = "CanNotDelete"
  notes      = "Production database deletion requires an approved change and lock removal."
}
