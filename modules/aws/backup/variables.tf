variable "region" {
  description = "Approved AWS region for this deployment. Configure the caller's AWS provider for this same region."
  type        = string
  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-1 or eu-central-1."
  }
}

variable "business_platform" {
  description = "Business-platform short code used in resource names and tags."
  type        = string
  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "business_platform must be an approved platform code: fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Deployment environment; use the organisation's approved environment names."
  type        = string
  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be Development, Staging / UAT, Production, Test, or Disaster recovery."
  }
}

variable "name_component" {
  description = "Short resource-name component appended to nwd-<platform>-<environment>."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9-]{1,20}$", var.name_component))
    error_message = "name_component must be 1-20 lowercase letters, digits, or hyphens."
  }
}

variable "service_class" {
  description = "Backup service class; determines retention and backup/restore-test schedules."
  type        = string
  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
  validation {
    condition     = var.environment != "Production" || contains(["Silver", "Gold"], var.service_class)
    error_message = "Production deployments must use Silver or Gold service class."
  }
}

variable "kms_key_arn" {
  description = "ARN of a customer-managed KMS key for encrypting the source backup vault."
  type        = string
  validation {
    condition     = can(regex("^arn:[^:]+:kms:[^:]+:[0-9]{12}:key/.+$", var.kms_key_arn))
    error_message = "kms_key_arn must be a KMS key ARN."
  }
}

variable "destination_vault_arn" {
  description = "ARN of the immutable destination vault in the separate backup account; its access policy and encryption key are managed externally."
  type        = string
  validation {
    condition     = can(regex("^arn:[^:]+:backup:[^:]+:[0-9]{12}:backup-vault:.+$", var.destination_vault_arn))
    error_message = "destination_vault_arn must be an AWS Backup vault ARN."
  }
}

variable "backup_service_role_arn" {
  description = "ARN of the IAM role AWS Backup assumes to create recovery points. Create and govern the role outside this module."
  type        = string
}

variable "restore_testing_role_arn" {
  description = "ARN of the IAM role AWS Backup assumes for restore testing. Create and govern the role outside this module."
  type        = string
}

variable "restore_test_resource_type" {
  description = "AWS Backup resource type to include in restore testing, for example EBS or RDS."
  type        = string
  validation {
    condition     = length(trimspace(var.restore_test_resource_type)) > 0
    error_message = "restore_test_resource_type must not be empty."
  }
}

variable "restore_test_resource_arns" {
  description = "Protected resource ARNs eligible for restore testing. Supply only resources supported by AWS Backup restore testing."
  type        = list(string)
  validation {
    condition     = length(var.restore_test_resource_arns) > 0
    error_message = "At least one restore_test_resource_arns entry is required."
  }
}

variable "notification_topic_arn" {
  description = "SNS topic ARN integrated with ServiceNow and the central logging/SIEM workflow for backup job failures."
  type        = string
  validation {
    condition     = can(regex("^arn:[^:]+:sns:[^:]+:[0-9]{12}:.+$", var.notification_topic_arn))
    error_message = "notification_topic_arn must be an SNS topic ARN."
  }
}

variable "tags" {
  description = "Resource tags. Include all organisation and client-required keys; the service-class value must equal service_class."
  type        = map(string)
  validation {
    condition = alltrue([for key in [
      "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
      "owner", "cost-center", "environment", "business-platform", "data-classification", "service-class"
    ] : contains(keys(var.tags), key)])
    error_message = "tags must include all organisation-required tags and client-required owner, cost-center, environment, business-platform, data-classification, and service-class tags."
  }
  validation {
    condition = try(contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], var.tags["CostCentre"]) && contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], var.tags["cost-center"]), false)
    error_message = "CostCentre and cost-center tags must use an approved FIN-PLATFORMS cost center."
  }
  validation {
    condition     = try(contains(["Public", "Internal", "Confidential", "Restricted", "PII", "PCI", "PCI (card data)"], var.tags["DataClassification"]) && contains(["Public", "Internal", "Confidential", "Restricted", "PII", "PCI", "PCI (card data)"], var.tags["data-classification"]), false)
    error_message = "Data classification tags must use an organisation-approved classification."
  }
  validation {
    condition     = try(contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.tags["business-platform"]), false)
    error_message = "business-platform tag must be an approved platform short code."
  }
}
