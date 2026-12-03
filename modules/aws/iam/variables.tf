variable "platform" {
  description = "Business platform identifier used in the approved role naming convention."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Environment name. Must match the Environment tag and the organisation's approved environment list."
  type        = string

  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be Development, Staging / UAT, Production, Test, or Disaster recovery."
  }
}

variable "component" {
  description = "Optional lowercase name component appended to the role name; use an empty string to omit it."
  type        = string
  default     = ""

  validation {
    condition     = var.component == "" || (length(var.component) <= 30 && can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", var.component)))
    error_message = "component must be empty or a lowercase alphanumeric hyphen-separated name of at most 30 characters."
  }
}

variable "deployment_region" {
  description = "AWS deployment context for regional governance validation. IAM is global; this value does not configure the caller's AWS provider region."
  type        = string
  default     = "eu-west-1"

  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.deployment_region)
    error_message = "deployment_region must be an approved AWS region: eu-west-1 or eu-central-1."
  }
}

variable "assume_role_policy" {
  description = "JSON trust policy. Limit trusted principals and actions; use approved federation and explicit conditions rather than static credentials."
  type        = string

  validation {
    condition     = can(jsondecode(var.assume_role_policy).Statement)
    error_message = "assume_role_policy must be valid JSON containing a Statement."
  }
}

variable "policy_document" {
  description = "JSON least-privilege permissions policy for the role. Do not include credentials or secrets."
  type        = string

  validation {
    condition     = can(jsondecode(var.policy_document).Statement)
    error_message = "policy_document must be valid JSON containing a Statement."
  }
}

variable "permissions_boundary_arn" {
  description = "ARN of an existing customer-managed IAM permissions boundary."
  type        = string

  validation {
    condition     = can(regex("^arn:[^:]+:iam::[0-9]{12}:policy/.+$", var.permissions_boundary_arn))
    error_message = "permissions_boundary_arn must be the ARN of an IAM customer-managed policy."
  }
}

variable "policy_description" {
  description = "Description for the customer-managed permissions policy."
  type        = string
  default     = "Least-privilege policy managed by Terraform"

  validation {
    condition     = length(var.policy_description) <= 1000
    error_message = "policy_description must be no longer than 1000 characters."
  }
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

variable "tags" {
  description = "Tags for the IAM role and policy. Must contain all organisation and client-mandated keys, with values consistent with the selected platform and environment."
  type        = map(string)

  validation {
    condition     = alltrue([for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification", "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"] : contains(keys(var.tags), key)])
    error_message = "tags must include all organisation and client-mandated tag keys, including both CostCentre and cost-center."
  }

  validation {
    condition = try(
      var.tags["Environment"] == var.environment &&
      var.tags["environment"] == lower(replace(replace(var.environment, " / ", "-"), " ", "-")) &&
      var.tags["business-platform"] == var.platform &&
      var.tags["CostCentre"] == var.tags["cost-center"] &&
      var.tags["cost-center"] == lookup({
        fin = "CC-1100", hr = "CC-1200", eng = "CC-2100", mfg = "CC-3200",
        ops = "CC-3100", prc = "CC-4100", cus = "CC-4200", ent = "CC-1300"
      }, var.platform, "") &&
      contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)", "Restricted"], var.tags["DataClassification"]) &&
      var.tags["data-classification"] == var.tags["DataClassification"] &&
      contains(["Bronze", "Silver", "Gold"], var.tags["service-class"]),
      false
    )
    error_message = "Environment and platform tags must match their inputs; CostCentre and cost-center must match the platform's approved cost centre; classification and service-class values must be approved."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "cost-center", ""))
    error_message = "cost-center must be one of the approved FIN-PLATFORMS cost centres."
  }

  validation {
    condition     = var.environment != "Production" || contains(["Silver", "Gold"], lookup(var.tags, "service-class", ""))
    error_message = "Production roles must be tagged with service-class Silver or Gold."
  }

  validation {
    condition     = length("nwd-${var.platform}-${lookup({"Development" = "dev", "Staging / UAT" = "staging", "Production" = "prod", "Test" = "test", "Disaster recovery" = "dr"}, var.environment, "invalid")}${var.component == "" ? "" : "-${var.component}"}") <= 64
    error_message = "The generated IAM role name must not exceed 64 characters."
  }
}
