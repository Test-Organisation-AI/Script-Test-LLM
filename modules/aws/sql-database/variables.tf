variable "region" {
  description = "AWS region for this database. The caller's AWS provider must use the same region."
  type        = string
  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-1 or eu-central-1, the approved AWS locations."
  }
}

variable "platform" {
  description = "Business platform code used in the resource name."
  type        = string
  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be an approved business platform code."
  }
}

variable "environment" {
  description = "Environment; Production enables deletion protection and Bronze is not permitted there."
  type        = string
  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be a supported ACME Bank environment."
  }
  validation {
    condition     = var.environment != "Production" || var.service_class != "Bronze"
    error_message = "Bronze service class is not permitted in Production."
  }
}

variable "component" {
  description = "Lowercase alphanumeric component name used in the database identifier."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,19}$", var.component))
    error_message = "component must be 1-20 lowercase letters, digits, or hyphens and start with a letter or digit."
  }
}

variable "service_class" {
  description = "Service class; determines backup retention and Gold Multi-AZ configuration."
  type        = string
  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
}

variable "engine_version" {
  description = "Approved PostgreSQL engine version; its major version selects the parameter group family."
  type        = string
}

variable "instance_class" {
  description = "Amazon RDS instance class selected for the workload and approved capacity."
  type        = string
}

variable "database_name" {
  description = "Initial PostgreSQL database name."
  type        = string
  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9_]{0,62}$", var.database_name))
    error_message = "database_name must start with a letter and contain at most 63 letters, digits, or underscores."
  }
}

variable "master_username" {
  description = "Initial RDS master username; its password is generated and managed by RDS in Secrets Manager."
  type        = string
  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9_]{0,62}$", var.master_username))
    error_message = "master_username must start with a letter and contain only letters, digits, or underscores."
  }
}

variable "kms_key_id" {
  description = "Existing customer-managed KMS key ID or ARN for database, snapshot, and log encryption. The key must be enabled and rotated yearly by the key owner."
  type        = string
  validation {
    condition     = trimspace(var.kms_key_id) != ""
    error_message = "kms_key_id must identify an existing customer-managed KMS key."
  }
}

variable "db_subnet_group_name" {
  description = "Existing private DB subnet group in the landing-zone VPC."
  type        = string
  validation {
    condition     = trimspace(var.db_subnet_group_name) != ""
    error_message = "db_subnet_group_name must not be empty."
  }
}

variable "vpc_security_group_ids" {
  description = "Existing security groups that allow only approved private application-tier access."
  type        = list(string)
  validation {
    condition     = length(var.vpc_security_group_ids) > 0
    error_message = "At least one existing private VPC security group is required."
  }
}

variable "allocated_storage_gib" {
  description = "Initial allocated storage in GiB."
  type        = number
  default     = 100
  validation {
    condition     = var.allocated_storage_gib >= 20 && var.allocated_storage_gib <= 65536
    error_message = "allocated_storage_gib must be between 20 and 65536."
  }
}

variable "max_allocated_storage_gib" {
  description = "Maximum storage autoscaling limit in GiB; must be at least the initial allocation."
  type        = number
  default     = 500
  validation {
    condition     = var.max_allocated_storage_gib >= var.allocated_storage_gib && var.max_allocated_storage_gib <= 65536
    error_message = "max_allocated_storage_gib must be at least allocated_storage_gib and no more than 65536."
  }
}

variable "backup_vault_name" {
  description = "Existing AWS Backup vault in this account for scheduled database recovery points."
  type        = string
}

variable "immutable_backup_vault_arn" {
  description = "ARN of the immutable destination vault in the separate backup account. Its vault lock and cross-account policy are managed outside this module."
  type        = string
}

variable "backup_role_arn" {
  description = "Existing AWS Backup IAM role ARN authorized to back up this RDS database and copy recovery points."
  type        = string
}

variable "backup_schedule" {
  description = "AWS Backup cron schedule. Coordinate the schedule and restore-point objectives with the platform operations team."
  type        = string
  default     = "cron(0 5 * * ? *)"
}

variable "backup_window" {
  description = "Preferred daily RDS automated-backup window in UTC, in hh:mm-hh:mm format."
  type        = string
  default     = "03:00-04:00"
}

variable "maintenance_window" {
  description = "Preferred weekly RDS maintenance window in UTC, in ddd:hh:mm-ddd:hh:mm format."
  type        = string
  default     = "sun:04:00-sun:05:00"
}

variable "tags" {
  description = "Resource tags. Must include the organisation and client-standard keys; CostCentre and cost-center must use an approved finance cost center."
  type        = map(string)
  validation {
    condition = alltrue([for k in [
      "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
      "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
    ] : contains(keys(var.tags), k) && try(trimspace(var.tags[k]) != "", false)])
    error_message = "tags must include non-empty values for all organisation and client-mandated tag keys."
  }
  validation {
    condition = contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], try(var.tags["CostCentre"], "")) && try(var.tags["CostCentre"] == var.tags["cost-center"], false)
    error_message = "CostCentre and cost-center must match an approved FIN-PLATFORMS cost center."
  }
  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)", "Restricted"], try(var.tags["DataClassification"], ""))
    error_message = "DataClassification must be an approved classification."
  }
  validation {
    condition     = try(lower(var.tags["service-class"]) == lower(var.service_class), false)
    error_message = "The service-class tag must match var.service_class."
  }
}
