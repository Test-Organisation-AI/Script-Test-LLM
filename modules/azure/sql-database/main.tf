locals {
  name = join("-", compact([
    "nwd",
    var.business_platform,
    var.environment,
    var.component
  ]))

  backup_retention_days = var.service_class == "Bronze" ? 7 : var.service_class == "Silver" ? 30 : 90

  # Azure SQL diagnostics are delivered to the supplied Log Analytics workspace.
  sql_log_categories = [
    "SQLSecurityAuditEvents",
    "Errors",
    "DatabaseWaitStatistics",
    "Timeouts",
    "Blocks",
    "Deadlocks"
  ]

  # Preserve the organisation's mandatory tag keys and provide the additional
  # client-standard tag names from the corresponding organisation tag values.
  effective_tags = merge(var.tags, {
    "owner"               = var.tags["Owner"]
    "cost-center"         = var.tags["CostCentre"]
    "environment"         = var.tags["Environment"]
    "business-platform"   = var.tags["BusinessUnit"]
    "data-classification" = var.tags["DataClassification"]
    "service-class"       = var.service_class
  })
}

resource "azurerm_mssql_server_transparent_data_encryption" "this" {
  server_id           = var.server_id
  key_vault_key_id    = var.customer_managed_key_id
  auto_rotation_enabled = true
}

resource "azurerm_mssql_database" "this" {
  name      = local.name
  server_id = var.server_id
  sku_name  = var.sku_name
  collation = var.collation

  zone_redundant = var.service_class == "Gold"

  short_term_retention_policy {
    retention_days = local.backup_retention_days
  }

  tags = local.effective_tags

  depends_on = [azurerm_mssql_server_transparent_data_encryption.this]
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "${local.name}-diagnostics"
  target_resource_id         = azurerm_mssql_database.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id
  log_analytics_destination_type = "Dedicated"

  dynamic "enabled_log" {
    for_each = local.sql_log_categories
    content {
      category = enabled_log.value
    }
  }
}

resource "azurerm_management_lock" "production" {
  count      = var.environment == "prod" ? 1 : 0
  name       = "${local.name}-delete-protection"
  scope      = azurerm_mssql_database.this.id
  lock_level = "CanNotDelete"
  notes      = "Production database deletion protection. Remove only through the approved change process."
}
