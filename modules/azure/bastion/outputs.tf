output "bastion_id" {
  description = "Resource ID of the Azure Bastion host."
  value       = azurerm_bastion_host.this.id
}

output "bastion_name" {
  description = "Generated Azure Bastion resource name."
  value       = azurerm_bastion_host.this.name
}

output "diagnostic_setting_id" {
  description = "Resource ID of the Bastion diagnostic setting forwarding audit logs to the supplied workspace."
  value       = azurerm_monitor_diagnostic_setting.this.id
}

output "deletion_lock_id" {
  description = "Management lock ID for Silver or Gold; null for Bronze."
  value       = try(azurerm_management_lock.this[0].id, null)
}

output "service_class_backup_retention_days" {
  description = "Client policy retention period in days for the selected service class; actual backup policy is managed outside this stateless Bastion module."
  value       = local.service_class_backup_retention_days[var.service_class]
}
