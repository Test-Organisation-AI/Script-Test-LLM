variable "region" {
  description = "AWS region. The caller-configured AWS provider must use this same region. Approved locations are eu-west-1 and eu-central-1."
  type        = string

  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-1 or eu-central-1."
  }
}

variable "platform" {
  description = "Business platform identifier used in resource names and the business-platform tag, such as fin, hr, eng, mfg, ops, prc, cus, or ent."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.platform))
    error_message = "platform must contain only lowercase letters, numbers, and hyphens."
  }
}

variable "environment" {
  description = "Deployment environment, for example Development, Staging / UAT, Test, Production, or Disaster recovery."
  type        = string

  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be one of the organisation's declared environments."
  }
}

variable "component" {
  description = "Short component suffix in the resource name. Defaults to secrets."
  type        = string
  default     = "secrets"

  validation {
    condition     = length(trimspace(var.component)) > 0
    error_message = "component must not be empty."
  }
}

variable "description" {
  description = "Non-sensitive description of the secret; do not put secret values or other sensitive data here."
  type        = string
  default     = "Managed by Terraform"
}

variable "service_class" {
  description = "Client service class. Production workloads may use only Silver or Gold."
  type        = string

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
}

variable "tags" {
  description = "Resource tags. Must include the organisation-mandated tags and the client's standard tag keys. The two cost-center keys and other duplicated values must carry consistent values."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in [
        "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
        "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
      ] : contains(keys(var.tags), key) && length(trimspace(try(var.tags[key], ""))) > 0
    ])
    error_message = "tags must include non-empty values for all organisation and client-mandated tag keys."
  }

  validation {
    condition = contains(
      ["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"],
      try(var.tags["CostCentre"], "")
    ) && try(var.tags["CostCentre"], "") == try(var.tags["cost-center"], "")
    error_message = "CostCentre and cost-center must match an approved FIN-PLATFORMS cost center."
  }

  validation {
    condition = contains(
      ["Public", "Internal", "Confidential", "PII", "PCI (card data)", "Restricted"],
      try(var.tags["DataClassification"], "")
    ) && try(var.tags["DataClassification"], "") == try(var.tags["data-classification"], "")
    error_message = "DataClassification and data-classification must match an organisation or client classification."
  }

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], try(var.tags["service-class"], ""))
    error_message = "the service-class tag must be Bronze, Silver, or Gold."
  }
}
