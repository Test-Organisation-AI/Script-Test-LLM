variable "region" {
  description = "AWS region for this deployment; must match the region configured on the caller's AWS provider. Approved locations are eu-west-1 and eu-central-1."
  type        = string
  default     = "eu-west-1"

  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-1 or eu-central-1."
  }
}

variable "platform" {
  description = "Business platform slug used in the resource name and platform cost-center validation (fin, hr, eng, mfg, ops, prc, cus, or ent)."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be one of the approved platform slugs: fin, hr, eng, mfg, ops, prc, cus, ent."
  }
}

variable "environment" {
  description = "Lowercase environment slug used in the resource name and required to match the Environment tag. Use values such as development, staging, production, test, or disaster-recovery."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.environment))
    error_message = "environment must contain only lowercase letters, digits, and hyphens."
  }
}

variable "component" {
  description = "Lowercase component slug used in the resource name."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.component)) && length("nwd-${var.platform}-${var.environment}-${var.component}") <= 32
    error_message = "component must contain only lowercase letters, digits, and hyphens, and the full ALB name must not exceed 32 characters."
  }
}

variable "vpc_id" {
  description = "ID of the existing workload VPC in the governed hub-and-spoke network."
  type        = string
}

variable "subnet_ids" {
  description = "IDs of at least two subnets in distinct Availability Zones in the same VPC."
  type        = list(string)

  validation {
    condition     = length(distinct(var.subnet_ids)) >= 2
    error_message = "subnet_ids must contain at least two distinct subnet IDs; use subnets in separate Availability Zones."
  }
}

variable "internal" {
  description = "Whether the ALB is internal. Defaults to private; set false only for approved public ingress behind the enterprise WAF."
  type        = bool
  default     = true
}

variable "ingress_cidrs" {
  description = "IPv4 CIDRs allowed to reach the ALB on HTTPS. For public ingress, supply only the approved enterprise WAF egress CIDRs and provide web_acl_arn."
  type        = list(string)

  validation {
    condition     = length(var.ingress_cidrs) > 0 && alltrue([for cidr in var.ingress_cidrs : can(cidrhost(cidr, 0))])
    error_message = "ingress_cidrs must contain at least one valid IPv4 CIDR."
  }
}

variable "target_security_group_id" {
  description = "Existing application target security group. The ALB security group permits egress only to this group on target_port; configure the target group to allow inbound HTTPS from the ALB security group."
  type        = string
}

variable "target_port" {
  description = "HTTPS port on application targets."
  type        = number
  default     = 443

  validation {
    condition     = var.target_port >= 1 && var.target_port <= 65535
    error_message = "target_port must be between 1 and 65535."
  }
}

variable "target_type" {
  description = "ALB target type for targets registered separately (instance or ip)."
  type        = string
  default     = "ip"

  validation {
    condition     = contains(["instance", "ip"], var.target_type)
    error_message = "target_type must be instance or ip."
  }
}

variable "health_check_path" {
  description = "HTTPS health-check path on the application targets."
  type        = string
  default     = "/health"
}

variable "certificate_arn" {
  description = "ARN of the existing ACM certificate for the HTTPS listener, in the same region as the ALB."
  type        = string
}

variable "web_acl_arn" {
  description = "ARN of the existing AWS WAFv2 regional web ACL. Required when internal is false; public ALBs are associated with this ACL."
  type        = string
  default     = null

  validation {
    condition     = var.internal || (var.web_acl_arn != null && length(trimspace(var.web_acl_arn)) > 0)
    error_message = "web_acl_arn must be provided for an internet-facing ALB."
  }
}

variable "access_logs_bucket_name" {
  description = "Name of the existing S3 bucket for ALB access logs. The bucket must be in the ALB region and have the required ALB delivery permissions and encryption configured."
  type        = string
}

variable "access_logs_prefix" {
  description = "Optional prefix for ALB access logs in the existing S3 bucket."
  type        = string
  default     = "load-balancer"
}

variable "tags" {
  description = "Resource tags. Must include all organisation and client-required keys, including a valid CostCentre, business-platform, and service-class."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification", "business-platform", "service-class"] : contains(keys(var.tags), key)
    ])
    error_message = "tags must include Owner, CostCentre, Environment, Application, BusinessUnit, DataClassification, business-platform, and service-class."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "CostCentre", ""))
    error_message = "CostCentre must be one of the approved FIN-PLATFORMS cost centers."
  }

  validation {
    condition     = lookup({ fin = "CC-1100", hr = "CC-1200", eng = "CC-2100", mfg = "CC-3200", ops = "CC-3100", prc = "CC-4100", cus = "CC-4200", ent = "CC-1300" }, lookup(var.tags, "business-platform", ""), "") == lookup(var.tags, "CostCentre", "")
    error_message = "CostCentre must match the approved cost center for the business-platform tag."
  }

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], lookup(var.tags, "service-class", "")) && (lower(lookup(var.tags, "Environment", "")) != "production" || contains(["Silver", "Gold"], lookup(var.tags, "service-class", "")))
    error_message = "service-class must be Bronze, Silver, or Gold; production requires Silver or Gold."
  }

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)"], lookup(var.tags, "DataClassification", ""))
    error_message = "DataClassification must be an organisation-approved classification."
  }

  validation {
    condition     = lower(lookup(var.tags, "Environment", "")) == var.environment
    error_message = "The Environment tag must match the lowercase environment input."
  }
}
