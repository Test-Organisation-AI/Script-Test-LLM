variable "region" {
  description = "AWS deployment region. The caller must configure the AWS provider for this same region. Current client and organisation location decisions conflict, so this validation intentionally rejects all locations pending resolution."
  type        = string

  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.region) && startswith(var.region, "us-")
    error_message = "No AWS region currently satisfies both the organisation's US region setting and the client's EU-only approved AWS locations and personal-data residency rule. Resolve the location decision before deployment."
  }
}

variable "business_platform" {
  description = "Approved business platform short name; used in the resource name and platform tagging."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "business_platform must be fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment_slug" {
  description = "Lowercase environment slug used in the resource name, such as dev, test, uat, prod, or dr."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{1,20}$", var.environment_slug))
    error_message = "environment_slug must contain 1-20 lowercase letters, digits, or hyphens."
  }
}

variable "component" {
  description = "Short lowercase application or component identifier used in the resource name."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{1,30}$", var.component))
    error_message = "component must contain 1-30 lowercase letters, digits, or hyphens."
  }
}

variable "golden_ami_id" {
  description = "AMI ID for the approved hardened, CIS-benchmarked image with required vulnerability and log agents installed."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^ami-[0-9a-f]+$", var.golden_ami_id))
    error_message = "golden_ami_id must be a valid-looking AWS AMI ID."
  }
}

variable "instance_type" {
  description = "EC2 instance type approved for the workload and platform quota."
  type        = string
}

variable "subnet_id" {
  description = "ID of a private subnet in the approved hub-and-spoke VPC; the subnet and routing are managed outside this module."
  type        = string
  nullable    = false
}

variable "security_group_ids" {
  description = "IDs of pre-existing least-privilege security groups. Do not allow direct public administration; use the enterprise ingress and bastion paths."
  type        = set(string)
  nullable    = false

  validation {
    condition     = length(var.security_group_ids) > 0
    error_message = "Provide at least one pre-existing security group."
  }
}

variable "iam_instance_profile" {
  description = "Pre-existing instance profile with least-privilege permissions and no static credentials."
  type        = string
  nullable    = false
}

variable "kms_key_arn" {
  description = "ARN of the customer-managed KMS key approved for this account and workload. Key creation and rotation are handled by the existing key-management service."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^arn:[^:]+:kms:[^:]+:[0-9]{12}:key/.+$", var.kms_key_arn))
    error_message = "kms_key_arn must be a customer-managed KMS key ARN."
  }
}

variable "root_volume_size_gib" {
  description = "Encrypted root EBS volume size in GiB."
  type        = number
  default     = 30

  validation {
    condition     = var.root_volume_size_gib >= 8 && var.root_volume_size_gib <= 16384
    error_message = "root_volume_size_gib must be between 8 and 16384 GiB."
  }
}

variable "service_class" {
  description = "Client service class. Its backup retention is 7, 30, or 90 days for Bronze, Silver, or Gold; the landing-zone AWS Backup policies must consume the service-class tag."
  type        = string

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
}

variable "tags" {
  description = "Resource tags. Include all organisation and client-mandated tag keys. Cost-centre tags must use an approved platform cost centre; client lowercase tag keys are also required."
  type        = map(string)

  validation {
    condition = alltrue([
      for k in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification", "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"] : contains(keys(var.tags), k)
    ])
    error_message = "tags must include all six organisation-mandated keys and the six client-mandated lowercase keys."
  }

  validation {
    condition = contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
    ], lookup(var.tags, "CostCentre", "")) && lookup(var.tags, "CostCentre", "") == lookup(var.tags, "cost-center", "")
    error_message = "CostCentre and cost-center must match one of the approved platform cost centres."
  }

  validation {
    condition     = lookup(var.tags, "business-platform", "") == var.business_platform
    error_message = "The business-platform tag must match business_platform."
  }

  validation {
    condition     = lookup(var.tags, "service-class", "") == var.service_class
    error_message = "The service-class tag must match service_class."
  }

  validation {
    condition = contains([
      "Public", "Internal", "Confidential", "Restricted", "PCI (card data)", "PII"
    ], lookup(var.tags, "DataClassification", "")) && lookup(var.tags, "DataClassification", "") == lookup(var.tags, "data-classification", "")
    error_message = "DataClassification and data-classification must match an organisation or client classification."
  }
}
