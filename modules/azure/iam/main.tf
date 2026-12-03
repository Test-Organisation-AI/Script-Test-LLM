locals {
  # Client naming convention: nwd-<platform>-<env>[-<component>].
  role_name = "nwd-${var.platform}-${var.environment}-${var.component}"

  effective_assignable_scopes = var.assignable_scopes == null ? [var.scope_id] : var.assignable_scopes
}

resource "azurerm_role_definition" "this" {
  name        = local.role_name
  scope       = var.scope_id
  description = var.description

  assignable_scopes = local.effective_assignable_scopes

  permissions {
    actions          = var.actions
    not_actions      = var.not_actions
    data_actions     = var.data_actions
    not_data_actions = var.not_data_actions
  }

  lifecycle {
    precondition {
      condition     = length(local.role_name) <= 128
      error_message = "The generated Azure role name must be no longer than 128 characters."
    }

    precondition {
      condition     = var.role_class != "Developer" || var.environment != "production"
      error_message = "The Developer role class is not allowed in the production environment."
    }

    precondition {
      condition     = contains(local.effective_assignable_scopes, var.scope_id)
      error_message = "assignable_scopes must include scope_id, the scope where this role definition is created."
    }
  }
}
