variable "resource_group_name" {
  description = "Existing Azure resource group for the SQL server, database, and private endpoint."
  type        = string
  nullable    = false
}

variable "location" {
  description = "Azure region. Current organisation and client residency inputs conflict; see the validation and README before use."
  type        = string
  default     = "westeurope"
  nullable    = false
  validation {
    condition     = contains(["US"], var.location) && contains(["westeurope", "northeurope"], var.location)
    error_message = "No location currently satisfies both organisation.regions (US) and the approved Azure/EU locations (westeurope, northeurope). Reconcile the residency policy before deploying."
  }
}

variable "business_platform" {
  description = "Approved business platform short code; used in resource names and checked against the client cost-centre catalogue."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "business_platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Environment code used in the client naming convention. Use prod for production so the deletion lock is enabled."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["dev", "test", "staging", "prod", "dr"], var.environment)
    error_message = "environment must be dev, test, staging, prod, or dr."
  }
  validation {
    condition     = var.environment != "prod" || contains(["Silver", "Gold"], var.service_class)
    error_message = "Production must use the Silver or Gold service class."
  }
}

variable "component" {
  description = "Short database component name, included in the generated database name."
  type        = string
  default     = "app"
  nullable    = false
  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.component)) && length(var.component) <= 30
    error_message = "component must be at most 30 lowercase letters, digits, or hyphens."
  }
}

variable "service_class" {
  description = "Client service class. Sets backup retention to 7, 30, or 90 days and enables zone redundancy for Gold."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
}

variable "sku_name" {
  description = "Azure SQL Database SKU, for example GP_Gen5_2. Confirm the selected SKU supports zone redundancy when using Gold."
  type        = string
  nullable    = false
}

variable "tenant_id" {
  description = "Microsoft Entra tenant ID used for the SQL server Entra administrator; provide through the caller's trusted configuration."
  type        = string
  nullable    = false
}

variable "entra_admin_login_username" {
  description = "Microsoft Entra administrator display/login name; this configures identity-based administration and is not a SQL password."
  type        = string
  nullable    = false
}

variable "entra_admin_object_id" {
  description = "Object ID of the approved Microsoft Entra administrator group or principal."
  type        = string
  nullable    = false
}

variable "customer_managed_key_id" {
  description = "Resource ID of the approved Key Vault key for SQL transparent data encryption. Key Vault, purge protection, access policy/RBAC, and key lifecycle are managed externally."
  type        = string
  nullable    = false
}

variable "private_endpoint_subnet_id" {
  description = "ID of an existing private-endpoint-enabled subnet in the approved hub-and-spoke network."
  type        = string
  nullable    = false
}

variable "private_dns_zone_id" {
  description = "ID of the existing privatelink.database.windows.net private DNS zone."
  type        = string
  nullable    = false
}

variable "log_analytics_workspace_id" {
  description = "Resource ID of the central Log Analytics workspace connected to Microsoft Sentinel. Diagnostic categories must be supported in the target workspace/region."
  type        = string
  nullable    = false
}

variable "tags" {
  description = "Tags applied to module resources. Include every organisation-mandated and client-standard tag key; cost-centre values are validated against the approved platform list."
  type        = map(string)
  nullable    = false
  validation {
    condition = alltrue([
      for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification", "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"] : contains(keys(var.tags), key)
    ])
    error_message = "tags must include the organisation-mandated keys and client-standard keys: Owner, CostCentre, Environment, Application, BusinessUnit, DataClassification, cost-center, owner, environment, business-platform, data-classification, service-class."
  }
  validation {
    condition = contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], lookup(var.tags, "CostCentre", "")) && contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], lookup(var.tags, "cost-center", ""))
    error_message = "CostCentre and cost-center tags must use an approved FIN-PLATFORMS cost center."
  }
  validation {
    condition     = contains(["Public", "Internal", "Confidential", "Restricted", "PCI", "PII", "PCI (card data)"], lookup(var.tags, "DataClassification", ""))
    error_message = "DataClassification must use a client classification or an organisation data classification."
  }
}
