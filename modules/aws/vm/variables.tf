variable "region" {
  description = "Approved AWS region. The caller must configure the AWS provider for the same region."
  type        = string
  default     = "eu-west-2"

  validation {
    condition     = contains(["eu-west-2", "eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-2, eu-west-1 or eu-central-1."
  }
}

variable "business_platform" {
  description = "Business platform short code used in the resource name and tags."
  type        = string
  default     = "ent"

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "business_platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Deployment environment; forms part of the resource name and tags."
  type        = string
  default     = "development"

  validation {
    condition     = contains(["development", "staging", "production", "test", "disaster-recovery"], var.environment)
    error_message = "environment must be development, staging, production, test, or disaster-recovery."
  }
}

variable "component" {
  description = "Name suffix for this VM component."
  type        = string
  default     = "vm"

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]+$", var.component))
    error_message = "component may contain only letters, digits, and hyphens."
  }
}

variable "service_class" {
  description = "Service class controls the exposed AWS Backup retention requirement. Bronze is not permitted in production."
  type        = string
  default     = "Silver"

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }

  validation {
    condition     = var.environment != "production" || contains(["Silver", "Gold"], var.service_class)
    error_message = "Production workloads must use Silver or Gold service class."
  }
}

variable "instance_type" {
  description = "EC2 instance type; select a workload-appropriate type after performance testing."
  type        = string
  default     = "t3.small"
}

variable "ami_id" {
  description = "Approved, hardened golden-image AMI ID. If null, the module falls back to the regional Amazon Linux 2023 public SSM parameter."
  type        = string
  default     = null
  nullable    = true
}

variable "vpc_id" {
  description = "VPC ID. If null, the default VPC is used."
  type        = string
  default     = null
  nullable    = true
}

variable "subnet_id" {
  description = "Subnet ID. If null, the first subnet in the selected VPC is used. When provided, vpc_id must also be provided."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition     = var.subnet_id == null || var.vpc_id != null
    error_message = "Set vpc_id when specifying subnet_id so the security group is created in the same VPC."
  }
}

variable "kms_key_arn" {
  description = "Existing customer-managed KMS key ARN for EBS. If null, the module creates a rotating customer-managed KMS key."
  type        = string
  default     = null
  nullable    = true
}

variable "instance_profile_name" {
  description = "Existing instance profile name. If null, the module creates a least-functionality profile with Systems Manager core access."
  type        = string
  default     = null
  nullable    = true
}

variable "root_volume_size" {
  description = "Encrypted gp3 root volume size in GiB."
  type        = number
  default     = 30

  validation {
    condition     = var.root_volume_size >= 8 && var.root_volume_size <= 16384
    error_message = "root_volume_size must be between 8 and 16384 GiB."
  }
}

variable "deletion_protection" {
  description = "Enable EC2 API termination protection."
  type        = bool
  default     = true
}

variable "user_data" {
  description = "Optional non-secret bootstrap script. Do not put credentials or secret values in user data."
  type        = string
  default     = null
  nullable    = true
}

variable "tags" {
  description = "Resource tags. Must include organisation and client-required keys; values are validated for the approved financial cost-centre list."
  type        = map(string)
  default = {
    Owner                = "unassigned"
    CostCentre           = "CC-1100"
    Environment          = "development"
    Application          = "unassigned"
    BusinessUnit         = "unassigned"
    DataClassification   = "Internal"
    "cost-center"       = "CC-1100"
    "owner"             = "unassigned"
    "environment"       = "development"
    "business-platform" = "ent"
    "data-classification" = "Internal"
    "service-class"     = "Silver"
  }

  validation {
    condition = alltrue([for key in [
      "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
      "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
    ] : contains(keys(var.tags), key)])
    error_message = "tags must include all organisation-mandated and client-standard tag keys."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], try(var.tags["CostCentre"], "")) && try(var.tags["CostCentre"], "") == try(var.tags["cost-center"], "")
    error_message = "CostCentre and cost-center must match one of the approved FIN-PLATFORMS cost centers."
  }
}
