variable "client_id" {
  description = "Client identifier used in resource names; ACME's approved identifier is nwd."
  type        = string
  default     = "nwd"

  validation {
    condition     = var.client_id == "nwd"
    error_message = "client_id must be the approved identifier nwd."
  }
}

variable "region" {
  description = "AWS provider region. Must match the caller-configured AWS provider and an approved AWS location."
  type        = string
  default     = "eu-west-2"

  validation {
    condition     = contains(["eu-west-2", "eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-2, eu-west-1 or eu-central-1, the approved AWS locations."
  }
}

variable "platform" {
  description = "Business platform short code used in the resource name."
  type        = string
  default     = "ent"

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be one of the approved business platform codes."
  }
}

variable "environment_code" {
  description = "Environment code used in resource names (dev, stg, prod, test, or dr)."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "stg", "prod", "test", "dr"], var.environment_code)
    error_message = "environment_code must be dev, stg, prod, test, or dr."
  }
}

variable "environment" {
  description = "Environment tag value. Production workloads must use Silver or Gold service class."
  type        = string
  default     = "Development"

  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be one of the organisation's approved environments."
  }
}

variable "component" {
  description = "Short component name appended to the approved resource naming convention."
  type        = string
  default     = "monitoring"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.component))
    error_message = "component may contain only lowercase letters, digits, and hyphens."
  }
}

variable "service_class" {
  description = "Workload service class. Production permits Silver or Gold; this log group retains logs for 90 days for all classes."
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

variable "kms_key_arn" {
  description = "Optional customer-managed KMS key ARN. When null, this module creates a rotating KMS key."
  type        = string
  default     = null
  nullable    = true
}

variable "alarm_topic_arn" {
  description = "Optional SNS topic ARN for alarm and OK notifications. When null, this module creates a KMS-encrypted topic; subscriptions must be configured separately."
  type        = string
  default     = null
  nullable    = true
}

variable "tags" {
  description = "Tags applied to module resources. Include all organisation and client-required keys; replace placeholder values before production use."
  type        = map(string)
  default = {
    Owner             = "unassigned"
    CostCentre        = "CC-1300"
    Environment       = "Development"
    Application       = "unassigned"
    BusinessUnit      = "unassigned"
    DataClassification = "Internal"
    owner             = "unassigned"
    cost-center       = "CC-1300"
    environment       = "Development"
    business-platform = "ent"
    data-classification = "Internal"
    service-class     = "Silver"
  }

  validation {
    condition = alltrue([for key in [
      "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
      "owner", "cost-center", "environment", "business-platform", "data-classification", "service-class"
    ] : contains(keys(var.tags), key)])
    error_message = "tags must include all organisation-mandated and client-required tag keys."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "cost-center", "")) && contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "CostCentre", ""))
    error_message = "cost-center and CostCentre must use an approved FIN-PLATFORMS cost center."
  }

  validation {
    condition     = lookup(var.tags, "service-class", "") == var.service_class && lookup(var.tags, "business-platform", "") == var.platform
    error_message = "service-class and business-platform tag values must match service_class and platform."
  }
}
