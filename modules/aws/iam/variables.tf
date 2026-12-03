variable "platform" {
  description = "Client business-platform short code used in the role name and cost-center validation."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Deployment environment; use one of the client-defined environment names."
  type        = string

  validation {
    condition     = contains(["Development", "Test", "Staging / UAT", "Production", "Disaster recovery"], var.environment)
    error_message = "environment must be Development, Test, Staging / UAT, Production, or Disaster recovery."
  }
}

variable "component" {
  description = "Lowercase component suffix in the role name, following nwd-<platform>-<env>-<component>."
  type        = string
  default     = "iam"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.component))
    error_message = "component must contain only lowercase letters, digits, and hyphens."
  }
}

variable "assume_role_policy_json" {
  description = "JSON IAM trust policy for approved federated or AWS service principals. Scope principals and conditions narrowly; do not use static credentials."
  type        = string

  validation {
    condition     = can(jsondecode(var.assume_role_policy_json))
    error_message = "assume_role_policy_json must be valid JSON for an IAM trust policy."
  }
}

variable "permissions_policy_json" {
  description = "Optional JSON permissions policy. Omit it to create a role without permissions attached; use least privilege and avoid wildcard actions or resources."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition     = var.permissions_policy_json == null || can(jsondecode(var.permissions_policy_json))
    error_message = "permissions_policy_json must be null or valid JSON for an IAM permissions policy."
  }
}

variable "permissions_boundary_arn" {
  description = "Optional ARN of an externally governed IAM permissions boundary."
  type        = string
  default     = null
  nullable    = true
}

variable "max_session_duration_seconds" {
  description = "Maximum role session duration in seconds."
  type        = number
  default     = 3600

  validation {
    condition     = var.max_session_duration_seconds >= 3600 && var.max_session_duration_seconds <= 43200
    error_message = "max_session_duration_seconds must be between 3600 and 43200."
  }
}

variable "service_class" {
  description = "Client service class recorded in the required service-class tag. Production requires Silver or Gold."
  type        = string

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
}

variable "tags" {
  description = "Tags applied to the IAM role and optional policy. Include every organisation- and client-mandated key; the required cost-center values are validated against the selected business platform."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in [
        "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
        "owner", "cost-center", "environment", "business-platform", "data-classification", "service-class"
      ] : contains(keys(var.tags), key) && trimspace(try(var.tags[key], "")) != ""
    ])
    error_message = "tags must contain non-empty values for all organisation and client mandatory tag keys."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], try(var.tags["cost-center"], ""))
    error_message = "The cost-center tag must be one of the approved FIN-PLATFORMS cost centers."
  }

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "Restricted", "PCI", "PCI (card data)", "PII"], try(var.tags["DataClassification"], "")) && contains(["Public", "Internal", "Confidential", "Restricted", "PCI", "PCI (card data)", "PII"], try(var.tags["data-classification"], ""))
    error_message = "DataClassification and data-classification tags must use a client or organisation data-classification value."
  }
}
