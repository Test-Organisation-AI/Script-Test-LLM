variable "region" {
  description = "Approved AWS region used as the module's deployment and audit-key region. Configure the caller's AWS provider for the same region."
  type        = string
  default     = "eu-west-1"

  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-1 or eu-central-1, the approved AWS locations."
  }
}

variable "tags" {
  description = "Tag map applied to taggable resources. Include all organisation and client-mandated keys; account-specific environment, platform, service class, and cost-centre values are set from accounts."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in [
        "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
        "owner", "cost-center", "environment", "business-platform", "data-classification", "service-class",
      ] : contains(keys(var.tags), key)
    ])
    error_message = "tags must include every organisation-mandated tag and each client-required lowercase tag."
  }

  validation {
    condition = contains(
      ["Public", "Internal", "Confidential", "Restricted", "PCI", "PII"],
      try(var.tags["DataClassification"], "")
    ) && contains(
      ["Public", "Internal", "Confidential", "Restricted", "PCI", "PII"],
      try(var.tags["data-classification"], "")
    )
    error_message = "DataClassification and data-classification must use a recognised client classification."
  }

  validation {
    condition = contains(
      ["Bronze", "Silver", "Gold"],
      try(var.tags["service-class"], "")
    )
    error_message = "tags.service-class must be Bronze, Silver, or Gold. Account-specific service class is set in accounts."
  }

  validation {
    condition = contains(local.allowed_cost_centers, try(var.tags["CostCentre"], "")) && contains(
      local.allowed_cost_centers,
      try(var.tags["cost-center"], "")
    ) && try(var.tags["CostCentre"] == var.tags["cost-center"], false)
    error_message = "CostCentre and cost-center must match an approved FIN-PLATFORMS cost center."
  }
}

variable "accounts" {
  description = "Member accounts to create, keyed by a unique platform-environment identifier. Use separate entries for every required platform and environment; account email addresses must be unique and usable by AWS Organizations."
  type = map(object({
    platform      = string
    environment   = string
    email         = string
    cost_center   = string
    service_class = string
  }))

  validation {
    condition = alltrue([
      for account in values(var.accounts) : contains(
        ["development", "test", "staging-uat", "production", "disaster-recovery"],
        account.environment
      ) && can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", account.platform))
    ])
    error_message = "Each account must use a lowercase platform slug and a supported environment slug."
  }

  validation {
    condition = alltrue([
      for account in values(var.accounts) : contains(local.allowed_cost_centers, account.cost_center)
    ])
    error_message = "Every account cost_center must be one of the approved FIN-PLATFORMS cost centers."
  }

  validation {
    condition = alltrue([
      for account in values(var.accounts) : contains(["Bronze", "Silver", "Gold"], account.service_class)
    ])
    error_message = "Every account service_class must be Bronze, Silver, or Gold."
  }

  validation {
    condition = alltrue([
      for account in values(var.accounts) : account.environment != "production" || contains(["Silver", "Gold"], account.service_class)
    ])
    error_message = "Production accounts must use Silver or Gold service class."
  }
}

variable "audit_bucket_name" {
  description = "Name of the pre-existing, centrally managed S3 audit bucket in the separate log-archive account. Its bucket policy must permit this organization trail."
  type        = string

  validation {
    condition     = length(trimspace(var.audit_bucket_name)) > 0
    error_message = "audit_bucket_name must identify the central log-archive bucket."
  }
}

variable "audit_s3_key_prefix" {
  description = "Prefix for organization CloudTrail log objects in the central audit bucket."
  type        = string
  default     = "nwd/cloudtrail"
}

variable "audit_kms_key_arn" {
  description = "ARN of a pre-existing customer-managed KMS key in the selected region. Its key policy must allow CloudTrail to encrypt trail logs."
  type        = string

  validation {
    condition     = can(regex("^arn:[^:]+:kms:[^:]+:[0-9]{12}:key/.+$", var.audit_kms_key_arn))
    error_message = "audit_kms_key_arn must be a customer-managed KMS key ARN."
  }
}
