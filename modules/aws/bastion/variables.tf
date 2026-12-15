variable "client_id" {
  description = "ACME client identifier used in resource naming."
  type        = string
  default     = "nwd"

  validation {
    condition     = var.client_id == "nwd"
    error_message = "client_id must be nwd, as required by the client naming standard."
  }
}

variable "platform" {
  description = "Business platform identifier used in names, for example fin, hr, or eng."
  type        = string
  default     = "ops"

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be one of the approved platform identifiers."
  }
}

variable "environment" {
  description = "Deployment environment; used in resource naming and production service-class validation."
  type        = string
  default     = "development"

  validation {
    condition     = contains(["development", "staging-uat", "production", "test", "disaster-recovery"], var.environment)
    error_message = "environment must be a supported ACME environment, using the documented lowercase form."
  }
}

variable "component" {
  description = "Short component name appended to the nwd-platform-env name."
  type        = string
  default     = "bastion"
}

variable "region" {
  description = "AWS region. Configure the caller's AWS provider for the same region."
  type        = string
  default     = "eu-west-2"

  validation {
    condition     = contains(["eu-west-2", "eu-west-1", "eu-central-1"], var.region)
    error_message = "AWS deployments are restricted to eu-west-2, eu-west-1 or eu-central-1."
  }
}

variable "vpc_id" {
  description = "VPC ID; when null, the default VPC is looked up. Prefer the landing-zone spoke VPC in production."
  type        = string
  default     = null
  nullable    = true
}

variable "subnet_ids" {
  description = "Private subnet IDs; when null, the module selects subnets tagged Tier=Private in the selected VPC. The first selected subnet hosts this single instance."
  type        = list(string)
  default     = null
  nullable    = true
}

variable "instance_profile_name" {
  description = "Existing instance profile name; when null, the module creates a profile with AmazonSSMManagedInstanceCore."
  type        = string
  default     = null
  nullable    = true
}

variable "kms_key_arn" {
  description = "Existing customer-managed KMS key ARN; when null, the module creates a rotating KMS key."
  type        = string
  default     = null
  nullable    = true
}

variable "instance_type" {
  description = "EC2 instance type for the SSM administration host."
  type        = string
  default     = "t3.micro"
}

variable "root_volume_size_gib" {
  description = "Encrypted gp3 root volume size in GiB."
  type        = number
  default     = 20

  validation {
    condition     = var.root_volume_size_gib >= 8 && var.root_volume_size_gib <= 100
    error_message = "root_volume_size_gib must be between 8 and 100 GiB."
  }
}

variable "service_class" {
  description = "Client service class. Silver and Gold are the only classes allowed for production."
  type        = string
  default     = "Silver"

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }

  validation {
    condition     = var.environment != "production" || contains(["Silver", "Gold"], var.service_class)
    error_message = "Production deployments must use Silver or Gold service class."
  }
}

variable "data_classification" {
  description = "Classification applied to the bastion and its tags."
  type        = string
  default     = "Internal"

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)"], var.data_classification)
    error_message = "data_classification must be one of ACME Bank's supported classifications."
  }
}

variable "tags" {
  description = "Resource tags. Include the organisation-required keys and client-standard tag keys; values must be supplied by the workload stack. Defaults are placeholders."
  type        = map(string)
  default = {
    Owner               = "unassigned"
    CostCentre          = "CC-1100"
    Environment         = "development"
    Application         = "unassigned"
    BusinessUnit        = "unassigned"
    DataClassification  = "Internal"
    owner               = "unassigned"
    cost-center         = "CC-1100"
    environment         = "development"
    business-platform   = "ops"
    data-classification = "Internal"
    service-class       = "Silver"
  }

  validation {
    condition = alltrue([for key in [
      "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
      "owner", "cost-center", "environment", "business-platform", "data-classification", "service-class"
    ] : contains(keys(var.tags), key)])
    error_message = "tags must include all organisation-mandatory and client-standard tag keys."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "cost-center", ""))
    error_message = "tags.cost-center must be an approved FIN-PLATFORMS cost center."
  }
}
