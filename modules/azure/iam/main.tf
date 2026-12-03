locals {
  # Logical context follows nwd-<platform>-<env>[-<component>]. Azure RBAC
  # assignments have no resource name or location field.
  logical_name = "${var.client_id}-${var.platform}-${var.environment}-${var.component}"
}

resource "azurerm_role_assignment" "this" {
  name                 = uuidv5("url", "${var.scope}|Reader|${var.principal_id}")
  scope                = var.scope
  role_definition_name = "Reader"
  principal_id         = var.principal_id
  principal_type       = var.principal_type
}
