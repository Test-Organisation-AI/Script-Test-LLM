output "role_definition_id" {
  description = "Azure resource ID of the custom role definition."
  value       = azurerm_role_definition.this.role_definition_resource_id
}

output "role_name" {
  description = "Generated Azure custom role name."
  value       = azurerm_role_definition.this.name
}

output "scope_id" {
  description = "Scope at which the role definition is created."
  value       = azurerm_role_definition.this.scope
}

output "assignable_scopes" {
  description = "Scopes where Azure permits this role to be assigned."
  value       = azurerm_role_definition.this.assignable_scopes
}
