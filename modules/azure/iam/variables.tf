variable "client_id" {
  description = "Client identifier for the logical deployment context."
  type        = string
  default     = "nwd"

  validation {
    condition     = var.client_id == "nwd"
    error_message = "client_id must be nwd, as required by the client identity standard."
  }
}

variable "platform" {
  description = "Business platform key used in the logical deployment context."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Environment associated with this assignment; deploy to the subscription or resource group designated for this platform and environment."
  type        = string

  validation {
    condition     = contains(["development", "test", "staging", "production", "disaster-recovery"], var.environment)
    error_message = "environment must be development, test, staging, production, or disaster-recovery."
  }
}

variable "component" {
  description = "Short component identifier used in the logical deployment context."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{1,30}$", var.component))
    error_message = "component must be 1-30 lowercase letters, digits, or hyphens."
  }
}

variable "scope" {
  description = "Subscription ARM ID or resource-group ARM ID to which the Reader assignment applies."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[0-9a-fA-F-]{36}(/resourceGroups/[^/]+)?$", var.scope))
    error_message = "scope must be a subscription ARM ID or a resource-group ARM ID within a subscription; tenant and management-group scopes are not accepted."
  }
}

variable "principal_id" {
  description = "Object ID of an Entra ID group, service principal, or managed identity. This is an identifier, not a credential."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F-]{36}$", var.principal_id))
    error_message = "principal_id must be a valid UUID object ID."
  }
}

variable "principal_type" {
  description = "Entra principal type. Workforce access should normally be granted to groups."
  type        = string
  default     = "Group"

  validation {
    condition     = contains(["Group", "ServicePrincipal", "ManagedIdentity"], var.principal_type)
    error_message = "principal_type must be Group, ServicePrincipal, or ManagedIdentity; direct user assignments are not allowed by this module."
  }
}

variable "region" {
  description = "Approved Azure location recorded as deployment context. Role assignments themselves are not regional."
  type        = string
  default     = "westeurope"

  validation {
    condition     = contains(["westeurope", "northeurope"], lower(var.region))
    error_message = "region must be westeurope or northeurope, as required by LOC-Azure and the approved Azure region standard."
  }
}

variable "service_class" {
  description = "Governance service class for this assignment's workload context. Production must use Silver or Gold."
  type        = string

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
}

variable "cost_center" {
  description = "Business platform cost-center value required by FIN-PLATFORMS."
  type        = string

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], var.cost_center)
    error_message = "cost_center must be one of the cost centers approved by FIN-PLATFORMS."
  }
}

variable "tags" {
  description = "Governance tag map. Required keys are validated; Azure RBAC role assignments do not support tags, so this map cannot be applied to the assignment itself."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in [
        "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
        "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
      ] : contains(keys(var.tags), key)
    ])
    error_message = "tags must include all organisation-mandated and client-mandated keys: Owner, CostCentre, Environment, Application, BusinessUnit, DataClassification, cost-center, owner, environment, business-platform, data-classification, and service-class."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "cost-center", ""))
    error_message = "tags[\"cost-center\"] must be an approved FIN-PLATFORMS cost center."
  }

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], lookup(var.tags, "service-class", ""))
    error_message = "tags[\"service-class\"] must be Bronze, Silver, or Gold."
  }

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "Restricted", "PCI (card data)", "PII"], lookup(var.tags, "data-classification", ""))
    error_message = "tags[\"data-classification\"] must use a classification approved by the client."
  }
}
