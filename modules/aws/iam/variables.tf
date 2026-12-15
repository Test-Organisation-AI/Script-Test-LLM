variable "region" {
  description = "Approved AWS region used as the deployment context; IAM roles are global."
  type        = string
  default     = "eu-west-2"

  validation {
    condition     = contains(["eu-west-2", "eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-2, eu-west-1 or eu-central-1, the approved AWS locations."
  }
}

variable "business_platform" {
  description = "Short business platform identifier used in the required nwd naming convention."
  type        = string
  default     = "ent"

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "business_platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Environment component of the role name. Production roles must carry Silver or Gold service class tags."
  type        = string
  default     = "development"

  validation {
    condition     = contains(["development", "staging", "production", "test", "disaster-recovery"], var.environment)
    error_message = "environment must be development, staging, production, test, or disaster-recovery."
  }
}

variable "component" {
  description = "Role name component appended to nwd-<platform>-<env>."
  type        = string
  default     = "iam-role"

  validation {
    condition     = can(regex("^[a-z0-9+=,.@_-]{1,32}$", var.component))
    error_message = "component must be 1-32 lowercase letters, digits, or IAM-safe punctuation."
  }
}

variable "description" {
  description = "Purpose of the IAM role."
  type        = string
  default     = "ACME Bank workload IAM role"
}

variable "max_session_duration" {
  description = "Maximum role session duration in seconds."
  type        = number
  default     = 3600

  validation {
    condition     = var.max_session_duration >= 3600 && var.max_session_duration <= 43200
    error_message = "max_session_duration must be between 3600 and 43200 seconds."
  }
}

variable "trusted_principal_arns" {
  description = "Exact IAM principal ARNs allowed to assume the role. Empty defaults to an unconfigured, unusable trust condition."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for arn in var.trusted_principal_arns : can(regex("^arn:[^:]+:iam::[0-9]{12}:(role|user)/", arn))])
    error_message = "trusted_principal_arns must contain IAM role or user ARNs with a 12-digit account ID. Prefer approved federated roles."
  }
}

variable "oidc_provider_arn" {
  description = "Optional ARN of an existing AWS IAM OIDC provider; the provider is not created by this module."
  type        = string
  default     = null
  nullable    = true
}

variable "oidc_condition_key" {
  description = "OIDC issuer host/path used as the IAM condition-key prefix, without https:// or a trailing colon. Set with oidc_provider_arn."
  type        = string
  default     = "token.actions.githubusercontent.com"

  validation {
    condition     = can(regex("^[A-Za-z0-9./-]+$", var.oidc_condition_key))
    error_message = "oidc_condition_key must contain only issuer host/path characters."
  }
}

variable "oidc_subjects" {
  description = "Exact OIDC subject claim values allowed to assume this role. Must be non-empty when oidc_provider_arn is set."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for subject in var.oidc_subjects : length(trimspace(subject)) > 0])
    error_message = "oidc_subjects entries must not be empty."
  }
}

variable "permissions_boundary_arn" {
  description = "Optional ARN of an existing customer-managed permissions boundary policy."
  type        = string
  default     = null
  nullable    = true
}

variable "policy_statements" {
  description = "Optional least-privilege inline policy statements. Wildcard actions and resources are rejected; an empty list grants no permissions."
  type = list(object({
    sid       = optional(string)
    effect    = optional(string, "Allow")
    actions   = list(string)
    resources = list(string)
  }))
  default = []

  validation {
    condition = alltrue([for statement in var.policy_statements :
      contains(["Allow", "Deny"], statement.effect) &&
      length(statement.actions) > 0 && length(statement.resources) > 0 &&
      alltrue([for action in statement.actions : action != "*" && !endswith(action, ":*")]) &&
      alltrue([for resource in statement.resources : resource != "*"])
    ])
    error_message = "Each policy statement needs actions and resources, Allow or Deny effect, and no wildcard actions or wildcard resources."
  }
}

variable "tags" {
  description = "Tags applied to the IAM role. Include the organisation's required tags and the client's additional cost-center and service-class tags."
  type        = map(string)
  default = {
    Owner             = "unassigned"
    CostCentre        = "CC-1300"
    Environment       = "development"
    Application       = "unassigned"
    BusinessUnit      = "unassigned"
    DataClassification = "Internal"
    owner             = "unassigned"
    cost-center       = "CC-1300"
    environment       = "development"
    business-platform = "ent"
    data-classification = "Internal"
    service-class     = "Silver"
  }

  validation {
    condition = alltrue([for key in [
      "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
      "owner", "cost-center", "environment", "business-platform", "data-classification", "service-class"
    ] : contains(keys(var.tags), key)])
    error_message = "tags must include all organisation-mandated keys and client-required cost-center, owner, environment, business-platform, data-classification, and service-class keys."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "cost-center", "")) && contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "CostCentre", ""))
    error_message = "cost-center and CostCentre must use an approved FIN-PLATFORMS cost center."
  }

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)", "Restricted"], lookup(var.tags, "DataClassification", "")) && contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)", "Restricted"], lookup(var.tags, "data-classification", ""))
    error_message = "DataClassification and data-classification must use an approved client classification."
  }

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], lookup(var.tags, "service-class", "")) && (lower(var.environment) != "production" || contains(["Silver", "Gold"], lookup(var.tags, "service-class", "")))
    error_message = "service-class must be Bronze, Silver, or Gold; production requires Silver or Gold."
  }

  validation {
    condition     = lookup(var.tags, "business-platform", "") == var.business_platform && lookup(var.tags, "environment", "") == var.environment && lookup(var.tags, "Environment", "") == var.environment
    error_message = "business-platform and environment tags must match the business_platform and environment inputs."
  }
}
