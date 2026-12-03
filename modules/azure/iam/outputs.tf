output "role_assignment_id" {
  description = "Azure resource ID of the RBAC assignment."
  value       = azurerm_role_assignment.this.id
}

output "role_definition_name" {
  description = "Role assigned by this module."
  value       = azurerm_role_assignment.this.role_definition_name
}

output "principal_id" {
  description = "Entra object ID receiving the role."
  value       = azurerm_role_assignment.this.principal_id
}

output "scope" {
  description = "Scope at which the role is assigned."
  value       = azurerm_role_assignment.this.scope
}
