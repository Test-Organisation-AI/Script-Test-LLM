variable "location" {
  description = "Azure location for the Key Vault. Restricted to the client's approved Azure locations."
  type        = string
  validation {
    condition     = contains(["westeurope", "northeurope"], var.location)
    error_message = "location must be westeurope or northeurope."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group in which to create the vault."
  type        = string
  nullable    = false
}

variable "tenant_id" {
  description = "Microsoft Entra tenant ID. Supply through the caller's configuration; do not hard-code it."
  type        = string
  nullable    = false
}

variable "platform" {
  description = "Business platform identifier used in the resource name and business-platform tag."
  type        = string
  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Workload environment; used to construct the approved nwd naming convention."
  type        = string
  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be Development, Staging / UAT, Production, Test, or Disaster recovery."
  }
}

variable "component" {
  description = "Short globally unique name component appended to nwd-<platform>-<env>; use a value such as kv-a12."
  type        = string
  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]{0,7}[a-zA-Z0-9]$", var.component)) && length(var.component) >= 2
    error_message = "component must be 2-9 alphanumeric or hyphen characters, starting and ending with an alphanumeric character."
  }
}

variable "key_name" {
  description = "Name of the customer-managed RSA key created in the vault."
  type        = string
  default     = "workload-key"
  validation {
    condition     = can(regex("^[a-zA-Z0-9-]{1,127}$", var.key_name))
    error_message = "key_name must contain 1-127 letters, numbers, or hyphens."
  }
}

variable "sku_name" {
  description = "Key Vault tier. Premium stores the generated key as an HSM-backed RSA-HSM key."
  type        = string
  default     = "Standard"
  validation {
    condition     = contains(["Standard", "Premium"], var.sku_name)
    error_message = "sku_name must be Standard or Premium."
  }
}

variable "service_class" {
  description = "Client service class. Production requires Silver or Gold; include the same value in the service-class tag."
  type        = string
  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
}

variable "log_analytics_workspace_id" {
  description = "Resource ID of the central Log Analytics workspace connected to the client's Microsoft Sentinel environment."
  type        = string
  nullable    = false
}

variable "tags" {
  description = "Resource tags. Must include all organisation and client-mandated tag keys and valid financial, environment, and classification values."
  type        = map(string)
  validation {
    condition = alltrue([
      for key in [
        "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
        "owner", "cost-center", "environment", "business-platform", "data-classification", "service-class"
      ] : contains(keys(var.tags), key) && trimspace(lookup(var.tags, key, "")) != ""
    ])
    error_message = "tags must include non-empty values for all organisation and client-mandated tag keys."
  }
  validation {
    condition = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "CostCentre", "")) && contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "cost-center", ""))
    error_message = "CostCentre and cost-center must be one of the approved FIN-PLATFORMS cost centers."
  }
  validation {
    condition = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)", "Restricted"], lookup(var.tags, "DataClassification", "")) && contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)", "Restricted"], lookup(var.tags, "data-classification", ""))
    error_message = "DataClassification and data-classification must use an approved client data classification."
  }
  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], lookup(var.tags, "service-class", ""))
    error_message = "service-class tag must be Bronze, Silver, or Gold."
  }
}
