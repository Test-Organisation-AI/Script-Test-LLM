variable "name_prefix" {
  description = "Lowercase workload name used as the component suffix for stack resources."
  type        = string
  default     = "regulated-sql"
}

variable "region" {
  description = "Approved AWS region; the caller-configured AWS provider must use the same region."
  type        = string
  default     = "eu-west-2"

  validation {
    condition     = contains(["eu-west-2", "eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-2, eu-west-1 or eu-central-1."
  }
}

variable "business_platform" {
  description = "Approved business platform short code used for resource names and tags."
  type        = string
  default     = "fin"

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "business_platform must be an approved platform code."
  }
}

variable "environment" {
  description = "Workload environment. Production databases receive deletion protection from the database component."
  type        = string
  default     = "Development"

  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be an approved workload environment."
  }
}

variable "service_class" {
  description = "Service class controls database availability and backup retention; Silver is the default balance of resilience and cost."
  type        = string
  default     = "Silver"

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
}

variable "database_name" {
  description = "Initial PostgreSQL database name."
  type        = string
  default     = "appdb"
}

variable "master_username" {
  description = "RDS master username; the database component manages its password in AWS Secrets Manager."
  type        = string
  default     = "dbadmin"
}

variable "instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.small"
}

variable "allocated_storage" {
  description = "Initial database storage in GiB."
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Maximum autoscaled database storage in GiB."
  type        = number
  default     = 100
}

variable "subnet_ids" {
  description = "Optional subnet IDs for a new DB subnet group; null uses the database component's default-VPC subnet behavior."
  type        = list(string)
  default     = null
}

variable "db_subnet_group_name" {
  description = "Optional existing DB subnet group name; null allows the database component to create a group."
  type        = string
  default     = null
}

variable "vpc_id" {
  description = "Optional VPC ID for a module-created security group; null uses the database component's default-VPC lookup."
  type        = string
  default     = null
}

variable "security_group_ids" {
  description = "Optional existing database security group IDs; null allows the database component to create a group with no inbound rules."
  type        = list(string)
  default     = null
}

variable "backup_schedule" {
  description = "AWS Backup cron schedule; the default runs daily at 05:00 UTC."
  type        = string
  default     = "cron(0 5 * * ? *)"
}

variable "cross_account_vault_arn" {
  description = "Optional ARN of an immutable destination vault in a separate backup account."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to all components. Replace the mandatory-tag placeholders with approved workload values before production use."
  type        = map(string)
  default = {
    Owner              = "unassigned"
    CostCentre         = "unassigned"
    Environment        = "unassigned"
    Application        = "unassigned"
    BusinessUnit       = "unassigned"
    DataClassification = "unassigned"
  }
}
