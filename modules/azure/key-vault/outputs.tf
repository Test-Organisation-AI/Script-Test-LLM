output "key_vault_id" {
  description = "Resource ID of the Key Vault."
  value       = azurerm_key_vault.this.id
}

output "key_vault_name" {
  description = "Generated Key Vault name."
  value       = azurerm_key_vault.this.name
}

output "key_vault_uri" {
  description = "Vault URI for clients with private network connectivity and appropriate RBAC permissions."
  value       = azurerm_key_vault.this.vault_uri
}

output "key_id" {
  description = "Versioned Key Vault key ID for use by Azure services that support customer-managed keys."
  value       = azurerm_key_vault_key.this.id
}

output "key_versionless_id" {
  description = "Versionless Key Vault key ID for services that support automatic key-version rollover."
  value       = azurerm_key_vault_key.this.versionless_id
}
