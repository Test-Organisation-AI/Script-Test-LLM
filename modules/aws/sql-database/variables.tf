variable "region" {
  description = "Approved AWS region. The caller's AWS provider must be configured for this same region."
  type        = string
  default     = "eu-west-1"

  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-1 or eu-central-1, the approved AWS regions."
  }
}

variable "business_platform" {
  description = "Platform short code used in the ACMEBank naming convention and cost-center controls."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "business_platform must be an approved platform code: fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Deployment environment; Production requires Silver or Gold service class."
  type        = string

  validation {
    condition     = contains(["Development", "Test", "Staging / UAT", "Production", "Disaster recovery"], var.environment)
    error_message = "environment must be one of the organisation's declared environments."
  }
}

variable "component" {
  description = "Lowercase database component name appended to nwd-<platform>-<env>."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,19}$", var.component))
    error_message = "component must start with a lowercase letter and contain only lowercase letters, digits, or hyphens (maximum 20 characters)."
  }
}

variable "service_class" {
  description = "Service class driving availability and backup retention: Bronze, Silver, or Gold."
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

variable "database_name" {
  description = "Initial PostgreSQL database name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9_]{0,62}$", var.database_name))
    error_message = "database_name must be 1-63 characters, start with a letter, and contain only letters, digits, or underscores."
  }
}

variable "master_username" {
  description = "Master database username; the password is generated and managed by RDS in Secrets Manager."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9_]{0,62}$", var.master_username))
    error_message = "master_username must be 1-63 characters, start with a letter, and contain only letters, digits, or underscores."
  }
}

variable "engine_version" {
  description = "PostgreSQL engine version compatible with parameter_group_family."
  type        = string
}

variable "parameter_group_family" {
  description = "RDS PostgreSQL parameter group family compatible with engine_version, for example postgres16."
  type        = string
  default     = "postgres16"
}

variable "instance_class" {
  description = "RDS instance class selected to meet workload capacity requirements."
  type        = string
}

variable "allocated_storage" {
  description = "Initial allocated storage in GiB."
  type        = number
  default     = 100

  validation {
    condition     = var.allocated_storage >= 20
    error_message = "allocated_storage must be at least 20 GiB."
  }
}

variable "max_allocated_storage" {
  description = "Maximum autoscaled storage in GiB; set to null to disable storage autoscaling."
  type        = number
  default     = 500
  nullable    = true
}

variable "private_subnet_ids" {
  description = "Subnet IDs for the private RDS subnet group, provided by the caller's network/landing-zone module."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "At least two private subnet IDs are required for resilient database placement."
  }
}

variable "vpc_security_group_ids" {
  description = "Security group IDs allowing only approved private application-tier ingress."
  type        = list(string)

  validation {
    condition     = length(var.vpc_security_group_ids) > 0
    error_message = "At least one VPC security group ID is required."
  }
}

variable "kms_key_arn" {
  description = "Customer-managed KMS key ARN for RDS storage, Performance Insights, and CloudWatch database logs."
  type        = string
}

variable "backup_vault_name" {
  description = "AWS Backup vault name in this account."
  type        = string
}

variable "immutable_copy_vault_arn" {
  description = "ARN of the immutable AWS Backup vault in the separate backup account. The vault and its lock policy are managed externally."
  type        = string
}

variable "backup_role_arn" {
  description = "IAM role ARN that AWS Backup assumes to back up and restore this RDS instance."
  type        = string
}

variable "backup_schedule" {
  description = "AWS Backup schedule expression. Defaults to a daily backup."
  type        = string
  default     = "cron(0 5 ? * * *)"
}

variable "backup_window" {
  description = "Preferred RDS automated-backup window in UTC."
  type        = string
  default     = "03:00-04:00"
}

variable "maintenance_window" {
  description = "Preferred RDS maintenance window in UTC."
  type        = string
  default     = "sun:04:00-sun:05:00"
}

variable "monitoring_interval" {
  description = "Enhanced Monitoring interval in seconds: 0 disables it; otherwise use 1, 5, 10, 15, 30, or 60."
  type        = number
  default     = 60

  validation {
    condition     = contains([0, 1, 5, 10, 15, 30, 60], var.monitoring_interval)
    error_message = "monitoring_interval must be 0, 1, 5, 10, 15, 30, or 60 seconds."
  }
}

variable "monitoring_role_arn" {
  description = "IAM role ARN for RDS Enhanced Monitoring; required when monitoring_interval is nonzero."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition     = var.monitoring_interval == 0 || (var.monitoring_role_arn != null && var.monitoring_role_arn != "")
    error_message = "monitoring_role_arn is required when Enhanced Monitoring is enabled."
  }
}

variable "tags" {
  description = "Resource tags. Must include every organisation and client-required tag; values are validated for service class, classification, and approved cost centers."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in [
        "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
        "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
      ] : contains(keys(var.tags), key)
    ])
    error_message = "tags must include all organisation-required keys (Owner, CostCentre, Environment, Application, BusinessUnit, DataClassification) and client-required keys (cost-center, owner, environment, business-platform, data-classification, service-class)."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "cost-center", ""))
    error_message = "tags[cost-center] must be one of the approved FIN-PLATFORMS cost centers."
  }

  validation {
    condition     = contains(["Public", "Internal", "PCI", "PII"], lookup(var.tags, "DataClassification", "")) && lookup(var.tags, "DataClassification", "") == lookup(var.tags, "data-classification", "")
    error_message = "Both classification tags must match and use Public, Internal, PCI, or PII."
  }

  validation {
    condition     = lookup(var.tags, "service-class", "") == var.service_class
    error_message = "tags[service-class] must match service_class."
  }
}
