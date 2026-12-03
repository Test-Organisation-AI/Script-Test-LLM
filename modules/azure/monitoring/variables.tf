variable "platform" {
  description = "Business-platform identifier used in the client resource naming convention."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Environment used in the client resource naming convention."
  type        = string

  validation {
    condition     = contains(["development", "staging-uat", "production", "test", "disaster-recovery"], var.environment)
    error_message = "environment must be development, staging-uat, production, test, or disaster-recovery."
  }
}

variable "component" {
  description = "Short component name included in generated diagnostic setting names."
  type        = string
  default     = "monitoring"

  validation {
    condition     = length(var.component) > 0 && can(regex("^[A-Za-z0-9-]+$", var.component))
    error_message = "component must contain only letters, numbers, and hyphens."
  }
}

variable "region" {
  description = "Approved Azure region of the target resources; use westeurope or northeurope."
  type        = string

  validation {
    condition     = contains(["westeurope", "northeurope"], lower(var.region))
    error_message = "region must be an approved Azure location: westeurope or northeurope."
  }
}

variable "workspace_region" {
  description = "Approved Azure region of the destination Log Analytics workspace."
  type        = string

  validation {
    condition     = contains(["westeurope", "northeurope"], lower(var.workspace_region))
    error_message = "workspace_region must be an approved Azure location: westeurope or northeurope."
  }
}

variable "log_analytics_workspace_id" {
  description = "Resource ID of the centrally managed Log Analytics workspace connected to Microsoft Sentinel."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.OperationalInsights/workspaces/[^/]+$", var.log_analytics_workspace_id))
    error_message = "log_analytics_workspace_id must be a Log Analytics workspace resource ID."
  }
}

variable "diagnostic_targets" {
  description = "Map of stable target keys to Azure resource IDs and the supported log and metric categories to enable."
  type = map(object({
    resource_id     = string
    log_categories  = set(string)
    metric_categories = set(string)
  }))

  validation {
    condition     = length(var.diagnostic_targets) > 0 && alltrue([for target in values(var.diagnostic_targets) : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/[^/]+/.+$", target.resource_id))])
    error_message = "Provide at least one diagnostic target with a valid Azure resource ID."
  }
}

variable "service_class" {
  description = "Client service class. Production must use Silver or Gold; select retention on the shared workspace accordingly."
  type        = string

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class) && (var.environment != "production" || contains(["Silver", "Gold"], var.service_class))
    error_message = "service_class must be Bronze, Silver, or Gold; production requires Silver or Gold."
  }
}

variable "tags" {
  description = "Required client tagging metadata. Diagnostic settings cannot carry tags; use this map when tagging the target resources and shared workspace."
  type        = map(string)

  validation {
    condition = alltrue([for key in [
      "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
      "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
    ] : contains(keys(var.tags), key) && length(trimspace(lookup(var.tags, key, ""))) > 0])
    error_message = "tags must include non-empty organisation and client-required tag keys, including cost-center, owner, environment, business-platform, data-classification, and service-class."
  }

  validation {
    condition = contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], lookup(var.tags, "CostCentre", "")) && contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], lookup(var.tags, "cost-center", ""))
    error_message = "CostCentre and cost-center tag values must be approved platform cost centers."
  }
}
