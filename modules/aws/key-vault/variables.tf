variable "region" {
  description = "AWS region for this key and secret. The AWS provider configured by the caller must use the same region."
  type        = string
  default     = "eu-west-2"

  validation {
    condition     = contains(["eu-west-2", "eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-2, eu-west-1 or eu-central-1, the approved AWS locations."
  }
}

variable "business_platform" {
  description = "Approved business-platform identifier used in the resource name and tags."
  type        = string
  default     = "ent"

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "business_platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Deployment environment; used in the resource name and tags."
  type        = string
  default     = "Development"

  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be an approved ACME Bank environment."
  }
}

variable "component" {
  description = "Lowercase name component appended to the nwd-platform-environment resource name."
  type        = string
  default     = "key-vault"

  validation {
    condition     = can(regex("^[a-z0-9-]{1,40}$", var.component))
    error_message = "component must contain only lowercase letters, numbers, and hyphens, and be at most 40 characters."
  }
}

variable "service_class" {
  description = "Service class used for governance tags and the corresponding backup-retention expectation."
  type        = string
  default     = "Silver"

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }

  validation {
    condition     = var.environment != "Production" || contains(["Silver", "Gold"], var.service_class)
    error_message = "Production workloads must use the Silver or Gold service class."
  }
}

variable "tags" {
  description = "Resource tags. Include all organisation-mandated and client-standard tag keys; values must match the selected platform, environment, classification, and service class."
  type        = map(string)
  default = {
    Owner             = "unassigned"
    CostCentre        = "CC-1300"
    Environment       = "Development"
    Application       = "unassigned"
    BusinessUnit      = "Enterprise"
    DataClassification = "Internal"
    owner             = "unassigned"
    cost-center       = "CC-1300"
    environment       = "Development"
    business-platform = "ent"
    data-classification = "Internal"
    service-class     = "Silver"
  }

  validation {
    condition = alltrue([for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification", "owner", "cost-center", "environment", "business-platform", "data-classification", "service-class"] : contains(keys(var.tags), key)])
    error_message = "tags must include all organisation-mandated and client-standard tag keys."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "CostCentre", "")) && lookup(var.tags, "CostCentre", "") == lookup(var.tags, "cost-center", "")
    error_message = "CostCentre and cost-center must match one of the approved FIN-PLATFORMS cost centers."
  }

  validation {
    condition     = lookup(var.tags, "business-platform", "") == var.business_platform && lookup(var.tags, "Environment", "") == var.environment && lookup(var.tags, "environment", "") == var.environment
    error_message = "Platform and environment tags must match business_platform and environment."
  }

  validation {
    condition     = lookup(var.tags, "service-class", "") == var.service_class
    error_message = "The service-class tag must match service_class."
  }

  validation {
    condition     = lookup(var.tags, "DataClassification", "") == lookup(var.tags, "data-classification", "") && contains(["Public", "Internal", "Confidential", "Restricted", "PII", "PCI (card data)"], lookup(var.tags, "DataClassification", ""))
    error_message = "DataClassification and data-classification must match an approved classification."
  }
}
