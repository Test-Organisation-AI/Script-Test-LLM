output "vm_id" {
  description = "Resource ID of the Linux virtual machine."
  value       = azurerm_linux_virtual_machine.this.id
}

output "vm_name" {
  description = "Client-convention VM name."
  value       = azurerm_linux_virtual_machine.this.name
}

output "network_interface_id" {
  description = "Resource ID of the private network interface."
  value       = azurerm_network_interface.this.id
}

output "private_ip_address" {
  description = "Private IP address assigned to the VM."
  value       = azurerm_network_interface.this.private_ip_address
}

output "system_assigned_identity_principal_id" {
  description = "Principal ID of the VM's system-assigned managed identity. Grant only the workload's required roles through the platform identity process."
  value       = azurerm_linux_virtual_machine.this.identity[0].principal_id
}
