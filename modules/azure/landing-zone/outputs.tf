output "management_group_id" {
  description = "Azure resource ID of the environment management group."
  value       = azurerm_management_group.environment.id
}

output "management_group_name" {
  description = "Azure management-group name following the nwd-platform-environment convention."
  value       = azurerm_management_group.environment.name
}

output "subscription_association_id" {
  description = "ID of the association between the supplied subscription and environment management group."
  value       = azurerm_management_group_subscription_association.this.id
}

output "activity_log_diagnostic_setting_id" {
  description = "ID of the subscription activity-log diagnostic setting."
  value       = azurerm_monitor_diagnostic_setting.activity_log.id
}

output "policy_assignment_ids" {
  description = "IDs of the approved-location and required-tag Azure Policy assignments."
  value = merge(
    { approved_locations = azurerm_management_group_policy_assignment.allowed_locations.id },
    { for tag, assignment in azurerm_management_group_policy_assignment.required_tag : "required_tag_${replace(lower(tag), "-", "_")}" => assignment.id }
  )
}
