output "database_id" {
  description = "Azure resource ID of the managed SQL database."
  value       = azurerm_mssql_database.this.id
}

output "database_name" {
  description = "Name assigned to the database using the organisation naming convention."
  value       = azurerm_mssql_database.this.name
}

output "database_zone_redundant" {
  description = "Whether zone redundancy is enabled for the database."
  value       = azurerm_mssql_database.this.zone_redundant
}

output "backup_retention_days" {
  description = "Configured short-term point-in-time restore retention in days."
  value       = local.backup_retention_days
}
