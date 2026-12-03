output "diagnostic_setting_ids" {
  description = "Map of target keys to created Azure Monitor diagnostic setting IDs."
  value       = { for key, setting in azurerm_monitor_diagnostic_setting.this : key => setting.id }
}

output "diagnostic_setting_names" {
  description = "Map of target keys to generated diagnostic setting names."
  value       = { for key, setting in azurerm_monitor_diagnostic_setting.this : key => setting.name }
}
