variable "platform" {
  description = "Platform component used in management group names, following nwd-<platform>-<env>."
  type        = string
  default     = "platform"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.platform))
    error_message = "platform must contain only lowercase letters, numbers, and hyphens."
  }
}

variable "environments" {
  description = "Environments for which this module creates management groups."
  type        = set(string)
  default     = ["Development", "Test", "Staging / UAT", "Production", "Disaster recovery"]

  validation {
    condition     = length(var.environments) > 0
    error_message = "At least one environment is required."
  }
}

variable "parent_management_group_id" {
  description = "ID of the existing parent management group under which environment groups are created."
  type        = string

  validation {
    condition     = length(trimspace(var.parent_management_group_id)) > 0
    error_message = "parent_management_group_id must be a non-empty Azure management group ID."
  }
}

variable "subscription_ids_by_environment" {
  description = "Subscription IDs to associate with each environment management group. Keys must match environments; subscriptions are provisioned separately."
  type        = map(list(string))
  default     = {}
}

variable "location" {
  description = "Azure location used by policy assignments. Must be an approved Azure location."
  type        = string
  default     = "westeurope"

  validation {
    condition     = contains(["westeurope", "northeurope"], var.location)
    error_message = "location must be westeurope or northeurope, the approved Azure locations."
  }
}

variable "policy_assignments" {
  description = "Existing Azure Policy definition IDs and optional JSON-encoded parameters for required landing-zone guardrails. Definitions must implement the named controls."
  type = map(object({
    definition_id = string
    parameters    = optional(string)
  }))

  validation {
    condition = alltrue([
      for key in ["allowed_locations", "deny_public_storage", "required_tags", "diagnostics", "deny_local_auth"] : contains(keys(var.policy_assignments), key)
    ]) && alltrue([
      for policy in values(var.policy_assignments) : length(trimspace(policy.definition_id)) > 0
    ])
    error_message = "policy_assignments must include allowed_locations, deny_public_storage, required_tags, diagnostics, and deny_local_auth, each with a non-empty definition_id."
  }
}

variable "tags" {
  description = "Tag map for use by taggable resources and policy parameters. Include the organisation's required tags and the client-standard tag keys."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([
      for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification", "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"] : contains(keys(var.tags), key)
    ])
    error_message = "tags must include all organisation-mandated and client-standard tag keys."
  }

  validation {
    condition = contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], lookup(var.tags, "CostCentre", "")) && contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], lookup(var.tags, "cost-center", ""))
    error_message = "CostCentre and cost-center must use an approved FIN-PLATFORMS cost center."
  }

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], lookup(var.tags, "service-class", ""))
    error_message = "service-class must be Bronze, Silver, or Gold."
  }
}
