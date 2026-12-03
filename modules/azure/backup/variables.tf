variable "location" {
  description = "Azure region for the vault. Client-approved locations are westeurope and northeurope."
  type        = string
  default     = "westeurope"

  validation {
    condition     = contains(["westeurope", "northeurope"], lower(var.location))
    error_message = "location must be westeurope or northeurope (client-approved EU Azure locations)."
  }
}

variable "resource_group_name" {
  description = "Existing resource group in the same subscription and region as the Recovery Services vault."
  type        = string
  nullable    = false
}

variable "platform" {
  description = "Client business platform short code used in the nwd naming convention."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], lower(var.platform))
    error_message = "platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Deployment environment; used in the resource name and checked against the client's environment vocabulary."
  type        = string

  validation {
    condition = contains([
      "Development",
      "Staging / UAT",
      "Production",
      "Test",
      "Disaster recovery",
    ], var.environment)
    error_message = "environment must be a client-approved environment."
  }
}

variable "component" {
  description = "Short lowercase component name appended to the nwd-platform-environment name. Use letters, digits, and hyphens."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9_-]{0,19}$", var.component))
    error_message = "component must be 1-20 alphanumeric, underscore, or hyphen characters and start with a letter or digit."
  }
}

variable "virtual_machine_id" {
  description = "Resource ID of the existing Azure virtual machine to protect."
  type        = string
  nullable    = false
}

variable "key_vault_key_id" {
  description = "Key Vault key identifier for customer-managed vault encryption. The vault managed identity must have the required key permissions."
  type        = string
  nullable    = false
}

variable "log_analytics_workspace_id" {
  description = "Existing central Log Analytics workspace ID connected to Microsoft Sentinel. Workspace retention and archive settings are managed separately."
  type        = string
  nullable    = false
}

variable "service_class" {
  description = "Client service class. Determines the configured daily backup retention: Bronze 7 days, Silver 30 days, Gold 90 days."
  type        = string

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }

  validation {
    condition     = var.environment != "Production" || contains(["Silver", "Gold"], var.service_class)
    error_message = "Production workloads must use the Silver or Gold service class."
  }
}

variable "backup_time_utc" {
  description = "Daily VM backup start time in UTC, in HH:MM format."
  type        = string
  default     = "23:00"

  validation {
    condition     = can(regex("^([01][0-9]|2[0-3]):[0-5][0-9]$", var.backup_time_utc))
    error_message = "backup_time_utc must be a valid 24-hour HH:MM time."
  }
}

variable "data_classification" {
  description = "Classification associated with the protected workload and its mandatory tags."
  type        = string

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)"], var.data_classification)
    error_message = "data_classification must be Public, Internal, Confidential, PII, or PCI (card data)."
  }
}

variable "tags" {
  description = "Tags applied to the taggable vault. Include all organisation and client-required keys; required values are validated."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in [
        "Owner",
        "CostCentre",
        "Environment",
        "Application",
        "BusinessUnit",
        "DataClassification",
        "owner",
        "cost-center",
        "environment",
        "business-platform",
        "data-classification",
        "service-class",
      ] : contains(keys(var.tags), key) && trimspace(lookup(var.tags, key, "")) != ""
    ])
    error_message = "tags must provide non-empty values for all organisation-mandated and client-required tag keys."
  }

  validation {
    condition = contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200",
      "CC-3100", "CC-4100", "CC-4200", "CC-1300",
    ], lookup(var.tags, "CostCentre", "")) && lookup(var.tags, "CostCentre", "") == lookup(var.tags, "cost-center", "")
    error_message = "CostCentre and cost-center must match an approved FIN-PLATFORMS cost center."
  }

  validation {
    condition = lookup(var.tags, "Environment", "") == var.environment &&
      lookup(var.tags, "environment", "") == lower(replace(replace(var.environment, " / ", "-"), " ", "-")) &&
      lookup(var.tags, "service-class", "") == var.service_class &&
      lookup(var.tags, "DataClassification", "") == var.data_classification &&
      lookup(var.tags, "data-classification", "") == var.data_classification &&
      lookup(var.tags, "business-platform", "") == lower(var.platform)
    error_message = "Environment, service-class, data-classification, and business-platform tag values must match their corresponding module inputs."
  }
}
