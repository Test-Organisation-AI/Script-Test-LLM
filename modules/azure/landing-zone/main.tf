locals {
  environment_groups = {
    for environment in var.environments : environment => {
      name = "nwd-${var.platform}-${trim(replace(lower(environment), "/[^a-z0-9-]/", "-"), "-")}"
    }
  }

  policy_assignments = {
    for pair in setproduct(keys(local.environment_groups), keys(var.policy_assignments)) :
    "${pair[0]}-${pair[1]}" => {
      environment = pair[0]
      policy_key  = pair[1]
    }
  }
}

resource "azurerm_management_group" "environment" {
  for_each = local.environment_groups

  name                       = each.value.name
  display_name               = each.value.name
  parent_management_group_id = var.parent_management_group_id
  subscription_ids           = lookup(var.subscription_ids_by_environment, each.key, [])
}

resource "azurerm_management_group_policy_assignment" "baseline" {
  for_each = local.policy_assignments

  name                 = "${replace(each.value.policy_key, "_", "-")}-${substr(sha1(each.value.environment), 0, 8)}"
  display_name         = "${each.value.policy_key} - ${each.value.environment}"
  management_group_id  = azurerm_management_group.environment[each.value.environment].id
  policy_definition_id = var.policy_assignments[each.value.policy_key].definition_id
  location             = var.location
  parameters           = var.policy_assignments[each.value.policy_key].parameters
}
