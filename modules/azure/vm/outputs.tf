output "virtual_machine_id" {
  description = "Resource ID of the deployed Azure Linux virtual machine."
  value       = azurerm_linux_virtual_machine.this.id
}

output "virtual_machine_name" {
  description = "Client-convention VM name."
  value       = azurerm_linux_virtual_machine.this.name
}

output "network_interface_id" {
  description = "Resource ID of the private network interface."
  value       = azurerm_network_interface.this.id
}

output "system_assigned_identity_principal_id" {
  description = "Principal ID of the VM's system-assigned managed identity."
  value       = azurerm_linux_virtual_machine.this.identity[0].principal_id
}

output "data_collection_rule_id" {
  description = "Resource ID of the guest telemetry data collection rule."
  value       = azurerm_monitor_data_collection_rule.this.id
}
