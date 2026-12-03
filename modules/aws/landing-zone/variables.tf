variable "region" {
  description = "Approved AWS region associated with this deployment. Configure the caller's AWS provider for the same region."
  type        = string
  default     = "eu-west-1"

  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-1 or eu-central-1 (LOC-AWS)."
  }
}

variable "accounts" {
  description = "Accounts to create, keyed by a stable caller-chosen identifier. Use one Development account per platform for the shared Development/Test non-production account."
  type = map(object({
    platform    = string
    environment = string
    email       = string
  }))

  validation {
    condition = alltrue([
      for account in values(var.accounts) : contains(
        ["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"],
        account.platform
      )
    ])
    error_message = "Each account platform must be an approved platform: fin, hr, eng, mfg, ops, prc, cus, or ent."
  }

  validation {
    condition = alltrue([
      for account in values(var.accounts) : contains(
        ["Development", "Staging / UAT", "Production", "Disaster recovery"],
        account.environment
      )
    ])
    error_message = "environment must be Development (shared Development/Test), Staging / UAT, Production, or Disaster recovery."
  }

  validation {
    condition = alltrue([
      for account in values(var.accounts) : account.environment != "Production" || var.tags["service-class"] != "Bronze"
    ])
    error_message = "Production accounts cannot use the Bronze service class (POL-SLA-01)."
  }
}

variable "tags" {
  description = "Resource and account tags. Include the organisation's mandatory keys and the client's lower-case governance tag keys."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in [
        "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
        "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
      ] : contains(keys(var.tags), key) && trimspace(var.tags[key]) != ""
    ])
    error_message = "tags must provide non-empty values for all organisation and client-mandated tag keys."
  }

  validation {
    condition = contains(
      ["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"],
      lookup(var.tags, "CostCentre", "")
    ) && lookup(var.tags, "CostCentre", "") == lookup(var.tags, "cost-center", "")
    error_message = "CostCentre and cost-center must match an approved FIN-PLATFORMS cost center."
  }

  validation {
    condition = contains(
      ["Public", "Internal", "Confidential", "PII", "PCI (card data)"],
      lookup(var.tags, "DataClassification", "")
    ) && lookup(var.tags, "DataClassification", "") == lookup(var.tags, "data-classification", "")
    error_message = "DataClassification and data-classification must match an approved organisation data classification."
  }

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], lookup(var.tags, "service-class", ""))
    error_message = "service-class must be Bronze, Silver, or Gold."
  }
}

variable "central_log_bucket_name" {
  description = "Name of the separately managed central log archive S3 bucket. Its policy must permit organization CloudTrail delivery and enforce the required archive protections."
  type        = string

  validation {
    condition     = length(trimspace(var.central_log_bucket_name)) > 0
    error_message = "central_log_bucket_name must not be empty."
  }
}

variable "central_log_kms_key_arn" {
  description = "ARN of the customer-managed KMS key used to encrypt organization CloudTrail logs. The key policy must permit CloudTrail use."
  type        = string

  validation {
    condition     = can(regex("^arn:[^:]+:kms:[^:]+:[0-9]{12}:key/", var.central_log_kms_key_arn))
    error_message = "central_log_kms_key_arn must be a KMS key ARN."
  }
}
