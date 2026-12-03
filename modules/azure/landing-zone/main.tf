locals {
  environment_token = replace(replace(lower(var.environment), " / ", "-"), " ", "-")
  management_group_name = "${var.client_id}-${var.platform}-${local.environment_token}"

  approved_locations = ["westeurope", "northeurope"]
  mandatory_tag_keys = toset([
    "Owner",
    "CostCentre",
    "Environment",
    "Application",
    "BusinessUnit",
    "DataClassification",
    "cost-center",
    "owner",
    "environment",
    "business-platform",
    "data-classification",
    "service-class",
  ])

  platform_cost_centres = {
    fin = "CC-1100"
    hr  = "CC-1200"
    eng = "CC-2100"
    mfg = "CC-3200"
    ops = "CC-3100"
    prc = "CC-4100"
    cus = "CC-4200"
    ent = "CC-1300"
  }

  tag_policy_names = {
    for key in local.mandatory_tag_keys : key => "require-tag-${replace(replace(lower(key), "_", "-"), " ", "-")}"
  }
}

resource "azurerm_management_group" "environment" {
  name                       = local.management_group_name
  display_name               = "${var.client_id}-${var.platform}-${local.environment_token}"
  parent_management_group_id = var.parent_management_group_id

  lifecycle {
    precondition {
      condition = (
        var.tags["CostCentre"] == local.platform_cost_centres[var.platform] &&
        var.tags["cost-center"] == local.platform_cost_centres[var.platform] &&
        var.tags["business-platform"] == var.platform &&
        contains(["Bronze", "Silver", "Gold"], var.tags["service-class"]) &&
        (var.environment != "Production" || contains(["Silver", "Gold"], var.tags["service-class"]))
      )
      error_message = "Cost-centre and business-platform tags must match the selected platform, and Production must use Silver or Gold service class."
    }
  }
}

resource "azurerm_management_group_subscription_association" "this" {
  management_group_id = azurerm_management_group.environment.id
  subscription_id     = var.subscription_id
}

resource "azurerm_policy_definition" "allowed_locations" {
  name                = "${var.client_id}-approved-locations"
  policy_type         = "Custom"
  mode                = "All"
  display_name        = "${var.client_id}: restrict resource locations"
  description         = "Deny resources deployed outside the approved Azure locations."
  management_group_id = azurerm_management_group.environment.id

  parameters = jsonencode({
    listOfAllowedLocations = {
      type = "Array"
      metadata = {
        displayName = "Approved locations"
      }
    }
  })

  policy_rule = jsonencode({
    if = {
      allOf = [
        { field = "location", exists = "true" },
        { field = "location", notIn = "[parameters('listOfAllowedLocations')]" }
      ]
    }
    then = { effect = "deny" }
  })
}

resource "azurerm_management_group_policy_assignment" "allowed_locations" {
  name                 = "${var.client_id}-approved-locations"
  display_name         = "${var.client_id}: approved Azure locations"
  management_group_id  = azurerm_management_group.environment.id
  policy_definition_id = azurerm_policy_definition.allowed_locations.id
  parameters = jsonencode({
    listOfAllowedLocations = { value = local.approved_locations }
  })
}

resource "azurerm_policy_definition" "required_tag" {
  for_each = local.tag_policy_names

  name                = each.value
  policy_type         = "Custom"
  mode                = "All"
  display_name        = "${var.client_id}: require ${each.key} tag"
  description         = "Deny resources that do not include the required ${each.key} tag."
  management_group_id = azurerm_management_group.environment.id

  policy_rule = jsonencode({
    if = {
      field  = "tags['${each.key}']"
      exists = "false"
    }
    then = { effect = "deny" }
  })
}

resource "azurerm_management_group_policy_assignment" "required_tag" {
  for_each = azurerm_policy_definition.required_tag

  name                 = each.value.name
  display_name         = "${var.client_id}: require ${each.key} tag"
  management_group_id  = azurerm_management_group.environment.id
  policy_definition_id = each.value.id
}

resource "azurerm_monitor_diagnostic_setting" "activity_log" {
  name                       = "${var.client_id}-${local.environment_token}-activity-log"
  target_resource_id         = "/subscriptions/${var.subscription_id}"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log { category = "Administrative" }
  enabled_log { category = "Security" }
  enabled_log { category = "ServiceHealth" }
  enabled_log { category = "Alert" }
  enabled_log { category = "Recommendation" }
  enabled_log { category = "Policy" }
  enabled_log { category = "Autoscale" }
  enabled_log { category = "ResourceHealth" }

  depends_on = [azurerm_management_group_subscription_association.this]
}
