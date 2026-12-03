variable "scope_id" {
  description = "Absolute Azure management group, subscription, or resource-group scope ID where the custom role is defined. Use the subscription for the applicable business platform and environment, consistent with the client subscription model."
  type        = string

  validation {
    condition     = startswith(var.scope_id, "/")
    error_message = "scope_id must be an absolute Azure scope ID beginning with '/'."
  }
}

variable "platform" {
  description = "Short business-platform identifier used in the generated role name, such as fin, hr, eng, mfg, ops, prc, cus, or ent."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.platform))
    error_message = "platform must contain only lowercase letters and numbers."
  }
}

variable "environment" {
  description = "Environment identifier in the role name: development, staging, production, test, or disaster-recovery. Use production exactly for production scopes."
  type        = string

  validation {
    condition     = contains(["development", "staging", "production", "test", "disaster-recovery"], var.environment)
    error_message = "environment must be development, staging, production, test, or disaster-recovery."
  }
}

variable "component" {
  description = "Role-specific name component appended to nwd-<platform>-<env>, for example reader, operator, or platform-admin."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", var.component))
    error_message = "component must use lowercase letters, numbers, and optional internal hyphens."
  }
}

variable "role_class" {
  description = "Client-standard role class. Developer is limited to non-production; this class label does not grant access by itself."
  type        = string

  validation {
    condition     = contains(["Reader", "Developer", "Operator", "Platform administrator"], var.role_class)
    error_message = "role_class must be Reader, Developer, Operator, or Platform administrator."
  }
}

variable "description" {
  description = "Purpose and ownership context for this custom role. Do not put secrets or personal data in the description."
  type        = string

  validation {
    condition     = length(trimspace(var.description)) > 0
    error_message = "description must not be empty."
  }
}

variable "actions" {
  description = "Explicit Azure control-plane actions granted by the role. Prefer the narrowest permissions possible; do not use the unrestricted '*' action."
  type        = list(string)

  validation {
    condition     = length(var.actions) > 0 && !contains(var.actions, "*")
    error_message = "actions must be non-empty and must not contain the unrestricted '*' action."
  }
}

variable "not_actions" {
  description = "Azure control-plane actions excluded from actions."
  type        = list(string)
  default     = []
}

variable "data_actions" {
  description = "Explicit Azure data-plane actions granted by the role."
  type        = list(string)
  default     = []
}

variable "not_data_actions" {
  description = "Azure data-plane actions excluded from data_actions."
  type        = list(string)
  default     = []
}

variable "assignable_scopes" {
  description = "Optional absolute Azure scopes where the role may be assigned. Defaults to scope_id. Must include scope_id."
  type        = list(string)
  default     = null

  validation {
    condition     = var.assignable_scopes == null || (length(var.assignable_scopes) > 0 && alltrue([for scope in var.assignable_scopes : startswith(scope, "/")]))
    error_message = "assignable_scopes must be null or a non-empty list of absolute Azure scope IDs."
  }
}

variable "tags" {
  description = "Validated client-mandated tags for interface consistency. Azure custom role definitions do not support tags, so this map is not applied to the role resource."
  type        = map(string)

  validation {
    condition = alltrue([for key in [
      "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
      "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
    ] : contains(keys(var.tags), key)])
    error_message = "tags must include the organisation and client-mandated tag keys: Owner, CostCentre, Environment, Application, BusinessUnit, DataClassification, cost-center, owner, environment, business-platform, data-classification, and service-class."
  }

  validation {
    condition     = !contains(keys(var.tags), "CostCentre") || contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], var.tags["CostCentre"])
    error_message = "CostCentre must be one of the approved client cost centers."
  }

  validation {
    condition     = !contains(keys(var.tags), "cost-center") || contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], var.tags["cost-center"])
    error_message = "cost-center must be one of the approved client cost centers."
  }

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.tags["service-class"])
    error_message = "service-class must be Bronze, Silver, or Gold."
  }
}
