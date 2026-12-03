variable "region" {
  description = "AWS region. The provider must be configured for the same approved region."
  type        = string

  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-1 or eu-central-1."
  }
}

variable "platform" {
  description = "Approved business platform identifier used in the resource name and cost-centre validation."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Environment code used in the resource name: dev, test, stg, prod, or dr. Deploy each environment into its separately governed AWS account."
  type        = string

  validation {
    condition     = contains(["dev", "test", "stg", "prod", "dr"], var.environment)
    error_message = "environment must be dev, test, stg, prod, or dr."
  }
}

variable "ami_id" {
  description = "AMI ID for the approved hardened, CIS-benchmarked golden image with required vulnerability and logging agents."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type selected to meet the workload requirements and account quotas."
  type        = string
}

variable "subnet_id" {
  description = "ID of an existing private subnet in the governed hub-and-spoke network."
  type        = string
}

variable "vpc_id" {
  description = "ID of the existing VPC containing the private subnet."
  type        = string
}

variable "source_security_group_ids" {
  description = "Non-empty list of security groups permitted to initiate SSH to this bastion. Do not use public CIDR-based ingress."
  type        = list(string)

  validation {
    condition     = length(var.source_security_group_ids) > 0
    error_message = "At least one approved source security group is required."
  }
}

variable "egress_cidr_blocks" {
  description = "Private or centrally inspected CIDR destinations permitted for HTTPS egress, such as the network egress and required service endpoints."
  type        = list(string)

  validation {
    condition     = length(var.egress_cidr_blocks) > 0 && alltrue([for cidr in var.egress_cidr_blocks : cidr != "0.0.0.0/0" && cidr != "::/0"])
    error_message = "Provide at least one approved HTTPS egress CIDR and do not allow unrestricted egress."
  }
}

variable "instance_profile_name" {
  description = "Name of an existing EC2 instance profile with least-privilege permissions for Systems Manager and the required logging and security agents."
  type        = string
}

variable "kms_key_arn" {
  description = "ARN of an existing customer-managed KMS key in the deployment region, with key policy permissions for EC2/EBS and CloudWatch Logs."
  type        = string
}

variable "service_class" {
  description = "Service class controlling the backup-retention-days tag: Bronze (7), Silver (30), or Gold (90). Actual backups must be configured by the account-level AWS Backup policy."
  type        = string

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
}

variable "tags" {
  description = "Resource tags. Must include organisation and client-mandated keys; CostCentre and cost-center must match the selected platform."
  type        = map(string)

  validation {
    condition = alltrue([for key in [
      "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
      "owner", "cost-center", "environment", "business-platform", "data-classification", "service-class"
    ] : contains(keys(var.tags), key)])
    error_message = "tags must include all organisation-mandated and client-mandated tag keys."
  }

  validation {
    condition = contains(
      ["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"],
      try(var.tags["CostCentre"], "")
    ) && contains(
      ["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"],
      try(var.tags["cost-center"], "")
    )
    error_message = "CostCentre and cost-center must be one of the approved FIN-PLATFORMS cost centres."
  }

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)"], try(var.tags["DataClassification"], "")) && contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)"], try(var.tags["data-classification"], ""))
    error_message = "DataClassification and data-classification must use an organisation-approved classification."
  }

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], try(var.tags["service-class"], ""))
    error_message = "The service-class tag must be Bronze, Silver, or Gold."
  }
}
