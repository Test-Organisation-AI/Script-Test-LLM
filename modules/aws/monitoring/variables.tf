variable "region" {
  description = "AWS region used by the caller-configured AWS provider. Configure that provider for this same region."
  type        = string

  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be an approved AWS location: eu-west-1 or eu-central-1."
  }
}

variable "platform" {
  description = "Business platform code used in the resource name and tags."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Deployment environment used in the resource name; examples include Development, Staging / UAT, Test, Disaster recovery, and Production."
  type        = string

  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be an approved ACME Bank environment."
  }
}

variable "component" {
  description = "Short lowercase component name appended to the nwd-platform-env resource name."
  type        = string
  default     = "monitoring"

  validation {
    condition     = can(regex("^[a-z0-9-]{1,40}$", var.component))
    error_message = "component must be 1-40 lowercase letters, digits, or hyphens."
  }
}

variable "service_class" {
  description = "Service class recorded in tags. Production workloads may use Silver or Gold only."
  type        = string

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class) && !(var.environment == "Production" && var.service_class == "Bronze")
    error_message = "service_class must be Bronze, Silver, or Gold; Production requires Silver or Gold."
  }
}

variable "data_classification" {
  description = "Classification recorded in tags for the workload whose logs are collected."
  type        = string

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)", "Restricted"], var.data_classification)
    error_message = "data_classification must be an approved organisation or client classification."
  }
}

variable "tags" {
  description = "Tags applied to taggable resources. Must include all organisation and client-mandated tag keys; the CostCentre and cost-center values must be approved cost centers."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in [
        "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
        "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
      ] : contains(keys(var.tags), key) && length(trimspace(try(var.tags[key], ""))) > 0
    ])
    error_message = "tags must provide non-empty values for all mandatory organisation and client tag keys."
  }

  validation {
    condition = contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], try(var.tags["CostCentre"], "")) && contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], try(var.tags["cost-center"], ""))
    error_message = "CostCentre and cost-center must use an approved FIN-PLATFORMS cost center."
  }

  validation {
    condition = try(var.tags["service-class"], "") == var.service_class && try(var.tags["DataClassification"], "") == var.data_classification && try(var.tags["data-classification"], "") == var.data_classification
    error_message = "service-class and both data-classification tags must match service_class and data_classification."
  }
}

variable "central_logging_destination_arn" {
  description = "ARN of a preconfigured, authorized CloudWatch Logs subscription destination that forwards logs to Microsoft Sentinel and the required archive pipeline."
  type        = string

  validation {
    condition     = can(regex("^arn:[^:]+:[^:]+:", var.central_logging_destination_arn))
    error_message = "central_logging_destination_arn must be an ARN for an existing, authorized logging destination."
  }
}

variable "subscription_role_arn" {
  description = "Optional IAM role ARN required by the configured CloudWatch Logs destination for delivery. Do not provide credentials or static keys."
  type        = string
  default     = null
  nullable    = true
}
