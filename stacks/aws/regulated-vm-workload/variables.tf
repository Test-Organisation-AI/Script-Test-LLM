variable "region" {
  description = "Approved AWS region; the caller-configured AWS provider must use the same region."
  type        = string
  default     = "eu-west-2"

  validation {
    condition     = contains(["eu-west-2", "eu-west-1", "eu-central-1"], var.region)
    error_message = "Choose an approved region: eu-west-2, eu-west-1 or eu-central-1."
  }
}

variable "name_prefix" {
  description = "Lowercase component-name prefix used for workload resources."
  type        = string
  default     = "regulated-vm"
}

variable "business_platform" {
  description = "Approved business platform short code."
  type        = string
  default     = "ent"

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "Choose an approved business platform short code."
  }
}

variable "environment" {
  description = "Workload environment."
  type        = string
  default     = "development"

  validation {
    condition     = contains(["development", "staging", "production", "test", "disaster-recovery"], var.environment)
    error_message = "Choose development, staging, production, test, or disaster-recovery."
  }
}

variable "service_class" {
  description = "Governance and backup-retention class; Silver is the default regulated-workload tier."
  type        = string
  default     = "Silver"

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
}

variable "instance_type" {
  description = "EC2 instance type; validate workload performance and cost before changing."
  type        = string
  default     = "t3.small"
}

variable "ami_id" {
  description = "Optional approved hardened AMI ID; null uses the VM module's Amazon Linux 2023 fallback."
  type        = string
  default     = null
  nullable    = true
}

variable "vpc_id" {
  description = "Optional VPC ID; null uses the VM module's default-VPC behavior."
  type        = string
  default     = null
  nullable    = true
}

variable "subnet_id" {
  description = "Optional subnet ID; when set, vpc_id must also be set."
  type        = string
  default     = null
  nullable    = true
}

variable "instance_profile_name" {
  description = "Optional existing EC2 instance profile name; null lets the VM module create its SSM-capable profile."
  type        = string
  default     = null
  nullable    = true
}

variable "root_volume_size" {
  description = "Encrypted gp3 root volume size in GiB."
  type        = number
  default     = 30
}

variable "deletion_protection" {
  description = "Enable EC2 termination protection."
  type        = bool
  default     = true
}

variable "user_data" {
  description = "Optional non-secret bootstrap script. Never place credentials or secret values in user data."
  type        = string
  default     = null
  nullable    = true
}

variable "trusted_principal_arns" {
  description = "Exact IAM principals allowed to assume the IAM module role; empty leaves its trust unconfigured."
  type        = list(string)
  default     = []
}

variable "oidc_provider_arn" {
  description = "Optional ARN of an existing IAM OIDC provider."
  type        = string
  default     = null
  nullable    = true
}

variable "oidc_condition_key" {
  description = "OIDC issuer host/path used as the IAM condition-key prefix."
  type        = string
  default     = "token.actions.githubusercontent.com"
}

variable "oidc_subjects" {
  description = "Exact OIDC subject claims permitted to assume the IAM role."
  type        = list(string)
  default     = []
}

variable "permissions_boundary_arn" {
  description = "Optional ARN of an existing customer-managed IAM permissions boundary."
  type        = string
  default     = null
  nullable    = true
}

variable "policy_statements" {
  description = "Optional least-privilege inline IAM policy statements; empty grants no additional permissions."
  type        = any
  default     = []
}

variable "alarm_topic_arn" {
  description = "Optional existing SNS topic ARN for monitoring notifications; null lets the monitoring module create its topic."
  type        = string
  default     = null
  nullable    = true
}

variable "backup_schedule" {
  description = "AWS Backup schedule; defaults to a daily backup at 05:00 UTC."
  type        = string
  default     = "cron(0 5 * * ? *)"
}

variable "cross_account_vault_arn" {
  description = "Optional ARN of an immutable destination vault in a separate backup account."
  type        = string
  default     = null
  nullable    = true
}

variable "tags" {
  description = "Shared resource tags. Organisation-mandated keys start as unassigned placeholders; replace them with approved workload values before production."
  type        = map(string)
  default = {
    Owner                 = "unassigned"
    CostCentre            = "unassigned"
    Environment           = "unassigned"
    Application           = "unassigned"
    BusinessUnit          = "unassigned"
    DataClassification    = "unassigned"
    owner                 = "unassigned"
    cost-center           = "CC-1300"
    environment           = "development"
    business-platform     = "ent"
    data-classification   = "Internal"
    service-class         = "Silver"
  }
}
