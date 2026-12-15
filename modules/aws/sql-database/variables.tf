variable "region" {
  description = "AWS region for the caller-configured AWS provider. The module validates this against the current provider region."
  type        = string
  default     = "eu-west-2"

  validation {
    condition     = contains(["eu-west-2", "eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be an approved AWS location: eu-west-2, eu-west-1 or eu-central-1."
  }
}

variable "client_id" {
  description = "Client identifier used in resource names; fixed by the client naming standard."
  type        = string
  default     = "nwd"

  validation {
    condition     = var.client_id == "nwd"
    error_message = "client_id must be nwd to follow the client naming standard."
  }
}

variable "business_platform" {
  description = "Business platform short code used in naming and tags."
  type        = string
  default     = "fin"

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "business_platform must be one of the approved platform codes."
  }
}

variable "environment" {
  description = "Workload environment; Production databases receive deletion protection."
  type        = string
  default     = "Development"

  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be one of the organisation's approved environments."
  }
}

variable "component" {
  description = "Resource component suffix in the nwd-<platform>-<env>[-<component>] naming convention."
  type        = string
  default     = "db"
}

variable "database_name" {
  description = "Initial PostgreSQL database name."
  type        = string
  default     = "appdb"
}

variable "master_username" {
  description = "RDS master username. Its password is generated and managed by RDS in AWS Secrets Manager; it is not exposed as a module input or output."
  type        = string
  default     = "dbadmin"
}

variable "service_class" {
  description = "Service class determines backup retention and Multi-AZ. Bronze is not permitted in Production."
  type        = string
  default     = "Silver"

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class) && !(var.environment == "Production" && var.service_class == "Bronze")
    error_message = "service_class must be Bronze, Silver, or Gold; Production requires Silver or Gold."
  }
}

variable "instance_class" {
  description = "RDS instance size; select a class appropriate to workload demand and approved quotas."
  type        = string
  default     = "db.t4g.small"
}

variable "allocated_storage" {
  description = "Initial database storage in GiB."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20
    error_message = "allocated_storage must be at least 20 GiB."
  }
}

variable "max_allocated_storage" {
  description = "Maximum autoscaled storage in GiB."
  type        = number
  default     = 100
}

variable "subnet_ids" {
  description = "Optional subnet IDs for a new DB subnet group. When null, subnets in the default VPC are used; provide landing-zone private subnets for production."
  type        = list(string)
  default     = null
  nullable    = true
}

variable "db_subnet_group_name" {
  description = "Optional existing DB subnet group name. When null, the module creates a group from subnet_ids or default VPC subnets."
  type        = string
  default     = null
  nullable    = true
}

variable "vpc_id" {
  description = "VPC ID for a module-created, no-inbound security group. When null, the default VPC is looked up."
  type        = string
  default     = null
  nullable    = true
}

variable "security_group_ids" {
  description = "Optional existing security group IDs. When null, the module creates a security group with no inbound rules."
  type        = list(string)
  default     = null
  nullable    = true
}

variable "kms_key_arn" {
  description = "Optional customer-managed KMS key ARN. When null, the module creates a rotating customer-managed KMS key."
  type        = string
  default     = null
  nullable    = true
}

variable "tags" {
  description = "Resource tags. Include all organisation and client-required keys; supplied values override the secure placeholders."
  type        = map(string)
  default = {
    Owner               = "unassigned"
    CostCentre          = "CC-1100"
    Environment         = "Development"
    Application         = "unassigned"
    BusinessUnit        = "unassigned"
    DataClassification  = "Internal"
    owner               = "unassigned"
    cost-center         = "CC-1100"
    environment         = "Development"
    business-platform   = "fin"
    data-classification = "Internal"
    service-class       = "Silver"
  }

  validation {
    condition = alltrue([
      for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification", "owner", "cost-center", "environment", "business-platform", "data-classification", "service-class"] : contains(keys(var.tags), key)
    ])
    error_message = "tags must include every organisation-mandated tag and each client-required tag key."
  }

  validation {
    condition = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "CostCentre", "")) && contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "cost-center", ""))
    error_message = "CostCentre and cost-center tag values must be approved FIN-PLATFORMS cost centers."
  }

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)", "Restricted"], lookup(var.tags, "DataClassification", "")) && contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)", "Restricted"], lookup(var.tags, "data-classification", ""))
    error_message = "Data classification tags must use an approved client classification."
  }
}
