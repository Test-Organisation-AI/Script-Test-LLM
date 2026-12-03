variable "tenant_id" {
  type        = string
  description = "Client / tenant identifier used in names and tags."

  validation {
    condition     = var.tenant_id == "nwd"
    error_message = "tenant_id must be nwd per CLI-001."
  }
}

variable "platform" {
  type        = string
  description = "Business platform short name used in the naming convention."
}

variable "environment" {
  type        = string
  description = "Environment name."

  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be one of the approved organisation environments."
  }
}

variable "region" {
  type        = string
  description = "AWS region. Restricted to approved locations."

  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-1 or eu-central-1 per LOC-AWS and data residency requirements."
  }
}

variable "name" {
  type        = string
  description = "Optional explicit instance name. Defaults to the organisation naming convention."
  default     = null
}

variable "ami_id" {
  type        = string
  description = "AMI identifier for the instance."
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type."
}

variable "subnet_id" {
  type        = string
  description = "Subnet ID supplied by the existing network module."
}

variable "security_group_ids" {
  type        = list(string)
  description = "Security group IDs supplied by the existing network module."
}

variable "iam_instance_profile" {
  type        = string
  description = "IAM instance profile name or ARN supplied by the caller."
  default     = null
}

variable "key_name" {
  type        = string
  description = "EC2 key pair name. Prefer no SSH key and access through approved enterprise controls."
  default     = null
}

variable "kms_key_arn" {
  type        = string
  description = "Customer-managed KMS key ARN for EBS encryption."
}

variable "root_volume_type" {
  type        = string
  description = "Root EBS volume type."
  default     = "gp3"
}

variable "root_volume_size" {
  type        = number
  description = "Root EBS volume size in GiB."
}

variable "data_volumes" {
  type = list(object({
    device_name = string
    volume_type  = string
    volume_size  = number
  }))
  description = "Additional encrypted EBS volumes."
  default     = []
}

variable "enable_termination_protection" {
  type        = bool
  description = "Enable termination protection for production-critical instances."
  default     = false
}

variable "user_data" {
  type        = string
  description = "Optional user data script."
  default     = null
  sensitive   = true
}

variable "owner" {
  type        = string
  description = "Mandatory Owner tag value."
}

variable "cost_centre" {
  type        = string
  description = "Mandatory CostCentre tag value. Must match the approved finance platforms."

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], var.cost_centre)
    error_message = "cost_centre must be one of the approved FIN-PLATFORMS cost centers."
  }
}

variable "application" {
  type        = string
  description = "Mandatory Application tag value."
}

variable "business_unit" {
  type        = string
  description = "Mandatory BusinessUnit tag value."
}

variable "data_classification" {
  type        = string
  description = "Mandatory DataClassification tag value."

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)"], var.data_classification)
    error_message = "data_classification must be one of the approved organisation data classifications."
  }
}

variable "tags" {
  type        = map(string)
  description = "Additional tags merged with mandatory organisational tags. Must not override mandatory tags."
  default     = {}

  validation {
    condition = alltrue([
      for k in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification"] : contains(keys(var.tags), k)
    ])
    error_message = "tags must include Owner, CostCentre, Environment, Application, BusinessUnit, and DataClassification."
  }
}
