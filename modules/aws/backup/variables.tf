variable "region" {
  description = "AWS region for the resources. The AWS provider configured by the caller must use this same region."
  type        = string
  default     = "eu-west-2"

  validation {
    condition     = contains(["eu-west-2", "eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-2, eu-west-1 or eu-central-1, the approved AWS locations."
  }
}

variable "business_platform" {
  description = "Approved business platform code used in the resource name and business-platform tag."
  type        = string
  default     = "fin"

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "business_platform must be an approved platform code."
  }
}

variable "environment" {
  description = "Workload environment, used in the resource name and environment tags."
  type        = string
  default     = "Development"

  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be one of the organisation's declared environments."
  }
}

variable "service_class" {
  description = "Backup service class. Bronze, Silver, and Gold retain recovery points for 7, 30, and 90 days respectively."
  type        = string
  default     = "Silver"

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }

  validation {
    condition     = var.environment != "Production" || contains(["Silver", "Gold"], var.service_class)
    error_message = "Production workloads must use Silver or Gold service class."
  }
}

variable "backup_schedule" {
  description = "AWS Backup cron schedule. Defaults to a daily backup at 05:00 UTC."
  type        = string
  default     = "cron(0 5 * * ? *)"
}

variable "cross_account_vault_arn" {
  description = "Optional ARN of an immutable destination vault in the separate backup account. Its account-side policy and vault lock must permit and protect copies."
  type        = string
  default     = null
  nullable    = true
}

variable "tags" {
  description = "Resource tags. Includes organisation-required and client-standard tag keys; service-class is set from var.service_class."
  type        = map(string)
  default = {
    Owner               = "unassigned"
    CostCentre          = "CC-1100"
    Environment         = "Development"
    Application         = "unassigned"
    BusinessUnit        = "fin"
    DataClassification  = "Internal"
    "cost-center"       = "CC-1100"
    "owner"             = "unassigned"
    "environment"       = "Development"
    "business-platform" = "fin"
    "data-classification" = "Internal"
    "service-class"     = "Silver"
  }

  validation {
    condition = alltrue([for key in [
      "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
      "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
    ] : contains(keys(var.tags), key)])
    error_message = "tags must include the organisation's mandatory keys and the client's standard tag keys."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], var.tags["CostCentre"]) && contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], var.tags["cost-center"])
    error_message = "CostCentre and cost-center must use an approved FIN-PLATFORMS cost center."
  }

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "Restricted", "PII", "PCI (card data)"], var.tags["DataClassification"]) && contains(["Public", "Internal", "Confidential", "Restricted", "PII", "PCI (card data)"], var.tags["data-classification"])
    error_message = "Data classification tags must use an approved client or organisation classification."
  }

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.tags["business-platform"]) && var.tags["business-platform"] == var.business_platform
    error_message = "business-platform must be an approved platform code matching var.business_platform."
  }

  validation {
    condition     = var.tags["service-class"] == var.service_class
    error_message = "The service-class tag must match var.service_class."
  }
}
