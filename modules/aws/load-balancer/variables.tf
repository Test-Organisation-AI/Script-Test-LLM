variable "region" {
  description = "AWS region for this load balancer. Must match the region configured on the caller's AWS provider."
  type        = string
  default     = "eu-west-2"

  validation {
    condition     = contains(["eu-west-2", "eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-2, eu-west-1 or eu-central-1, the approved AWS locations."
  }
}

variable "platform" {
  description = "Business platform short name used in the resource name (for example fin, hr, eng, or ent)."
  type        = string
  default     = "ent"

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be an approved business platform short name."
  }
}

variable "environment" {
  description = "Environment used in the resource name. Use production, staging, development, test, or dr."
  type        = string
  default     = "development"

  validation {
    condition     = contains(["production", "staging", "development", "test", "dr"], lower(var.environment))
    error_message = "environment must be production, staging, development, test, or dr."
  }
}

variable "component" {
  description = "Short component name appended to the nwd-platform-environment resource name."
  type        = string
  default     = "lb"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.component))
    error_message = "component may contain only lowercase letters, numbers, and hyphens."
  }
}

variable "service_class" {
  description = "Service class controlling load balancer deletion protection and the service-class tag."
  type        = string
  default     = "Silver"

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }

  validation {
    condition     = lower(var.environment) != "production" || contains(["Silver", "Gold"], var.service_class)
    error_message = "Production workloads must use Silver or Gold service class."
  }
}

variable "internal" {
  description = "Whether the load balancer is internal. Internal is the secure default; public load balancers require the enterprise WAF."
  type        = bool
  default     = true
}

variable "vpc_id" {
  description = "VPC ID. When null, the module discovers the account's default VPC."
  type        = string
  default     = null
}

variable "subnet_ids" {
  description = "Subnets for the load balancer. When null, the module discovers subnets in the selected VPC; provide private subnets for internal workloads. At least two Availability Zones are required."
  type        = list(string)
  default     = null

  validation {
    condition     = var.subnet_ids == null || length(var.subnet_ids) >= 2
    error_message = "When supplied, subnet_ids must contain at least two subnet IDs."
  }
}

variable "ingress_cidr_blocks" {
  description = "Approved CIDR sources allowed to connect to HTTPS on the load balancer. Leave empty by default; public load balancers must use an approved WAF security group instead."
  type        = list(string)
  default     = []
}

variable "ingress_security_group_ids" {
  description = "Security group IDs allowed to connect to HTTPS on this load balancer; use the enterprise WAF security group for public ingress."
  type        = list(string)
  default     = []
}

variable "certificate_arn" {
  description = "ACM certificate ARN for the HTTPS listener. Null omits the listener; obtain and manage certificates through the existing key-vault / certificate workflow."
  type        = string
  default     = null
}

variable "waf_web_acl_arn" {
  description = "Enterprise AWS WAFv2 web ACL ARN. Required when internal is false."
  type        = string
  default     = null

  validation {
    condition     = var.internal || var.waf_web_acl_arn != null
    error_message = "A public load balancer requires the enterprise WAF web ACL ARN."
  }
}

variable "target_port" {
  description = "HTTPS port on registered targets."
  type        = number
  default     = 443

  validation {
    condition     = var.target_port >= 1 && var.target_port <= 65535
    error_message = "target_port must be between 1 and 65535."
  }
}

variable "target_type" {
  description = "Target group target type."
  type        = string
  default     = "ip"

  validation {
    condition     = contains(["instance", "ip", "lambda"], var.target_type)
    error_message = "target_type must be instance, ip, or lambda."
  }
}

variable "health_check_path" {
  description = "HTTPS health check path on registered targets."
  type        = string
  default     = "/"
}

variable "log_bucket_name" {
  description = "Central S3 access-log bucket created and governed by the existing monitoring/logging module. Null leaves ALB access logging unconfigured."
  type        = string
  default     = null
}

variable "log_bucket_prefix" {
  description = "Optional prefix for access logs in the central S3 bucket."
  type        = string
  default     = "load-balancers"
}

variable "data_classification" {
  description = "Classification of data served through this load balancer."
  type        = string
  default     = "Internal"

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)"], var.data_classification)
    error_message = "data_classification must be an organization-approved classification."
  }
}

variable "tags" {
  description = "Resource tags. Include organization-mandated tags and client platform tags; service-class is set from service_class."
  type        = map(string)
  default = {
    Owner             = "unassigned"
    CostCentre        = "CC-1300"
    Environment       = "development"
    Application       = "unassigned"
    BusinessUnit      = "unassigned"
    DataClassification = "Internal"
    "cost-center"     = "CC-1300"
    owner             = "unassigned"
    environment       = "development"
    "business-platform" = "ent"
    "data-classification" = "Internal"
    "service-class"   = "Silver"
  }

  validation {
    condition = alltrue([
      for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification", "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"] : contains(keys(var.tags), key)
    ])
    error_message = "tags must include the organization's mandatory tags and the client's required cost-center, owner, environment, business-platform, data-classification, and service-class tags."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "cost-center", ""))
    error_message = "tags.cost-center must be an approved FIN-PLATFORMS cost center."
  }
}
