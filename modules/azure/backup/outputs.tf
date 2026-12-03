output "vault_id" {
  description = "ID of the Recovery Services vault."
  value       = azurerm_recovery_services_vault.this.id
}

output "vault_name" {
  description = "Generated nwd-platform-environment-component vault name."
  value       = azurerm_recovery_services_vault.this.name
}

output "backup_policy_id" {
  description = "ID of the service-class backup policy."
  value       = azurerm_backup_policy_vm.this.id
}

output "protected_vm_id" {
  description = "ID of the VM backup protection resource."
  value       = azurerm_backup_protected_vm.this.id
}
