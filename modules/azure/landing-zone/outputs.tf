output "management_group_ids" {
  description = "IDs of the environment management groups created by this module."
  value       = { for environment, group in azurerm_management_group.environment : environment => group.id }
}

output "management_group_names" {
  description = "Azure management group names, following the nwd-<platform>-<env> convention."
  value       = { for environment, group in azurerm_management_group.environment : environment => group.name }
}

output "policy_assignment_ids" {
  description = "IDs of the required policy assignments created for each environment."
  value       = { for key, assignment in azurerm_management_group_policy_assignment.baseline : key => assignment.id }
}
