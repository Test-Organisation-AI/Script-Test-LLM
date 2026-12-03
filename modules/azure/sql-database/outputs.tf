output "sql_server_id" {
  description = "Resource ID of the Azure SQL logical server."
  value       = azurerm_mssql_server.this.id
}

output "sql_server_name" {
  description = "Generated Azure SQL logical server name."
  value       = azurerm_mssql_server.this.name
}

output "database_id" {
  description = "Resource ID of the Azure SQL database."
  value       = azurerm_mssql_database.this.id
}

output "database_name" {
  description = "Generated Azure SQL database name."
  value       = azurerm_mssql_database.this.name
}

output "private_endpoint_id" {
  description = "Resource ID of the SQL private endpoint."
  value       = azurerm_private_endpoint.this.id
}

output "server_identity_principal_id" {
  description = "System-assigned managed identity principal ID for externally configured Key Vault permissions."
  value       = azurerm_mssql_server.this.identity[0].principal_id
}
