variable "client_id" {
  description = "Client identifier used in the landing-zone naming convention. ACME Bank's confirmed identifier is nwd."
  type        = string
  default     = "nwd"

  validation {
    condition     = var.client_id == "nwd"
    error_message = "client_id must be nwd, as required by CLI-001."
  }
}

variable "platform" {
  description = "Business platform identifier used in the management-group name and tags."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Environment represented by this landing-zone management group."
  type        = string

  validation {
    condition = contains([
      "Development", "Staging / UAT", "Production", "Test", "Disaster recovery"
    ], var.environment)
    error_message = "environment must be one of the organisation's approved environment names."
  }
}

variable "parent_management_group_id" {
  description = "ID of the existing Azure parent management group beneath which this environment management group is created."
  type        = string
}

variable "subscription_id" {
  description = "ID of the existing subscription for this business platform and environment. Subscription provisioning is outside this module."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be a subscription UUID."
  }
}

variable "region" {
  description = "Approved Azure region for this deployment context. Azure's approved location IDs are westeurope and northeurope; region is validated even though management groups are global resources."
  type        = string
  default     = "westeurope"

  validation {
    condition     = contains(["westeurope", "northeurope"], lower(var.region))
    error_message = "region must be westeurope or northeurope (LOC-Azure)."
  }
}

variable "log_analytics_workspace_id" {
  description = "Resource ID of the centrally managed Log Analytics workspace that receives subscription activity logs. Configure Sentinel and retention on the shared logging platform."
  type        = string
}

variable "tags" {
  description = "Required organisation and client tag values. The module validates required keys and values and creates deny policies for missing mandatory tags on resources in the managed scope; management groups themselves are not taggable."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in [
        "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
        "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
      ] : contains(keys(var.tags), key) && trimspace(lookup(var.tags, key, "")) != ""
    ])
    error_message = "tags must provide non-empty values for all organisation and client-mandated tag keys."
  }

  validation {
    condition = contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], lookup(var.tags, "CostCentre", "")) && contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], lookup(var.tags, "cost-center", ""))
    error_message = "CostCentre and cost-center must use a FIN-PLATFORMS approved cost center."
  }

  validation {
    condition = contains([
      "Public", "Internal", "Confidential", "Restricted", "PII", "PCI (card data)"
    ], lookup(var.tags, "DataClassification", "")) && contains([
      "Public", "Internal", "Confidential", "Restricted", "PII", "PCI (card data)"
    ], lookup(var.tags, "data-classification", ""))
    error_message = "DataClassification and data-classification must use an approved organisation/client classification."
  }

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], lookup(var.tags, "service-class", ""))
    error_message = "service-class must be Bronze, Silver, or Gold. Production requires Silver or Gold."
  }
}
