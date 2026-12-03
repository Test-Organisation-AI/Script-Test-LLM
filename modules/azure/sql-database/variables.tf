variable "server_id" {
  description = "Resource ID of the existing Azure SQL logical server. The server must be in the approved location and configured for private access and Entra ID authentication."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]Sql/servers/[^/]+$", var.server_id))
    error_message = "server_id must be the resource ID of an Azure SQL logical server."
  }
}

variable "customer_managed_key_id" {
  description = "Key Vault key resource ID used as the SQL server's transparent data encryption protector. The server managed identity must have the required key permissions."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^https://[^/]+[.]vault[.]azure[.]net/keys/[^/]+", var.customer_managed_key_id))
    error_message = "customer_managed_key_id must be a Key Vault key URI."
  }
}

variable "log_analytics_workspace_id" {
  description = "Resource ID of the Log Analytics workspace receiving SQL audit and operational diagnostics. The workspace should be connected to Microsoft Sentinel."
  type        = string
  nullable    = false
}

variable "business_platform" {
  description = "Approved business platform code used in the database name, for example fin or eng."
  type        = string
  nullable    = false

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "business_platform must be an approved platform code: fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Environment naming code. Use prod for production so production-only controls are applied."
  type        = string
  nullable    = false

  validation {
    condition     = contains(["dev", "staging", "prod", "test", "dr"], var.environment)
    error_message = "environment must be dev, staging, prod, test, or dr."
  }
}

variable "component" {
  description = "Short database component name appended to the nwd-<platform>-<env> name."
  type        = string
  nullable    = false

  validation {
    condition     = length(var.component) <= 40 && can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", var.component))
    error_message = "component must be a lowercase alphanumeric name with optional single hyphens, no longer than 40 characters."
  }
}

variable "location" {
  description = "Azure region for this database deployment. Only westeurope and northeurope are approved; it must match the existing SQL server's region."
  type        = string
  nullable    = false

  validation {
    condition     = contains(["westeurope", "northeurope"], var.location)
    error_message = "location must be westeurope or northeurope."
  }
}

variable "service_class" {
  description = "Service class controlling backup retention and zone redundancy: Bronze, Silver, or Gold. Production must use Silver or Gold."
  type        = string
  default     = "Silver"
  nullable    = false

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }

  validation {
    condition     = var.environment != "prod" || contains(["Silver", "Gold"], var.service_class)
    error_message = "Production databases must use the Silver or Gold service class."
  }
}

variable "sku_name" {
  description = "Azure SQL database SKU name, selected to meet the workload's capacity and service-level needs. Gold requires a SKU and region that support zone redundancy."
  type        = string
  nullable    = false
}

variable "collation" {
  description = "SQL database collation."
  type        = string
  default     = "SQL_Latin1_General_CP1_CI_AS"
}

variable "tags" {
  description = "Tag map. Must contain every organisation-mandated tag with a non-empty value; CostCentre must be an approved platform cost centre. Client-standard lowercase tag aliases are added by the module."
  type        = map(string)
  nullable    = false

  validation {
    condition = alltrue([
      for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification"] :
      contains(keys(var.tags), key) && trimspace(lookup(var.tags, key, "")) != ""
    ])
    error_message = "tags must include non-empty Owner, CostCentre, Environment, Application, BusinessUnit, and DataClassification values."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "CostCentre", ""))
    error_message = "CostCentre must be an approved cost centre: CC-1100, CC-1200, CC-2100, CC-3200, CC-3100, CC-4100, CC-4200, or CC-1300."
  }

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)"], lookup(var.tags, "DataClassification", ""))
    error_message = "DataClassification must be one of the organisation's approved classifications."
  }
}
