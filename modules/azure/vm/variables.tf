variable "location" {
  description = "Azure location. Approved locations are westeurope and northeurope; organisation residency currently conflicts with these choices, so validation fails closed until the organisation region is corrected."
  type        = string
  default     = "westeurope"

  validation {
    condition = contains(["westeurope", "northeurope"], lower(var.location)) && contains(["us"], lower(var.location))
    error_message = "No Azure location currently satisfies both the organisation's declared US region and the approved Azure EU locations. Resolve the organisation region policy before deploying."
  }
}

variable "resource_group_name" {
  description = "Existing resource group in the approved subscription and Azure location."
  type        = string
}

variable "business_platform" {
  description = "Business platform short name used in the VM name and platform cost-centre validation."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.business_platform)
    error_message = "business_platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Environment name used in the VM name and tags. Use a stable lowercase-safe value such as dev, test, uat, prod, or dr."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.environment))
    error_message = "environment may contain only lowercase letters, numbers, and hyphens."
  }
}

variable "component" {
  description = "Optional name component appended to the client naming convention."
  type        = string
  default     = "vm"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.component))
    error_message = "component may contain only lowercase letters, numbers, and hyphens."
  }
}

variable "vm_size" {
  description = "Azure VM SKU selected under the platform's quota and capacity process."
  type        = string
}

variable "availability_zone" {
  description = "Azure availability zone for this VM, when supported by the selected location and SKU. A single VM is not itself zone redundant."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition     = var.availability_zone == null || contains(["1", "2", "3"], var.availability_zone)
    error_message = "availability_zone must be null, 1, 2, or 3."
  }
}

variable "subnet_id" {
  description = "ID of an existing private subnet in the platform's hub-and-spoke network. No public IP is created."
  type        = string
}

variable "enable_accelerated_networking" {
  description = "Enable accelerated networking only when supported by the selected SKU and subnet."
  type        = bool
  default     = false
}

variable "source_image_id" {
  description = "Resource ID of the approved, CIS-benchmarked hardened Linux image. The image build must include the approved vulnerability and log agents."
  type        = string
}

variable "admin_username" {
  description = "Non-root local Linux administrator name. Authentication uses an SSH public key; passwords are disabled."
  type        = string
}

variable "admin_ssh_public_key" {
  description = "SSH public key for initial VM access. Supply the public key only; private keys must remain in an approved secrets service or operator environment."
  type        = string
}

variable "disk_encryption_set_id" {
  description = "ID of an existing customer-managed Azure Disk Encryption Set backed by the security-owned Key Vault key."
  type        = string
}

variable "os_disk_storage_account_type" {
  description = "Managed OS disk storage type selected for the workload."
  type        = string
  default     = "Premium_LRS"

  validation {
    condition     = contains(["Premium_LRS", "Premium_ZRS", "StandardSSD_LRS", "StandardSSD_ZRS"], var.os_disk_storage_account_type)
    error_message = "Use a supported managed disk type; unmanaged disks are not permitted."
  }
}

variable "data_collection_rule_id" {
  description = "ID of the centrally managed Data Collection Rule that sends approved guest logs and security events to the central monitoring/Sentinel estate."
  type        = string
}

variable "log_analytics_workspace_id" {
  description = "Resource ID of the central Log Analytics workspace configured for the approved Sentinel retention and archive policy."
  type        = string
}

variable "recovery_vault_name" {
  description = "Name of the existing Azure Recovery Services vault in the separate backup subscription."
  type        = string
}

variable "recovery_vault_resource_group_name" {
  description = "Resource group containing the existing Recovery Services vault."
  type        = string
}

variable "backup_policy_id" {
  description = "ID of the existing Azure Backup policy for the selected service class, configured with the required retention and restore-test schedule."
  type        = string
}

variable "service_class" {
  description = "Client service class. Bronze workloads are not permitted in production; Silver and Gold are permitted."
  type        = string

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
}

variable "is_production" {
  description = "Set true for a production workload; production requires Silver or Gold."
  type        = bool
  default     = false

  validation {
    condition     = !var.is_production || contains(["Silver", "Gold"], var.service_class)
    error_message = "Production workloads must use the Silver or Gold service class."
  }
}

variable "backup_retention_days" {
  description = "Retention configured in the referenced backup policy. Must match the service-class standard: Bronze 7, Silver 30, Gold 90 days."
  type        = number

  validation {
    condition = (
      (var.service_class == "Bronze" && var.backup_retention_days == 7) ||
      (var.service_class == "Silver" && var.backup_retention_days == 30) ||
      (var.service_class == "Gold" && var.backup_retention_days == 90)
    )
    error_message = "backup_retention_days must be 7 for Bronze, 30 for Silver, or 90 for Gold; ensure the referenced Azure Backup policy matches."
  }
}

variable "tags" {
  description = "Resource tags. Must include organisation-mandated keys and client-standard keys; values are applied to taggable resources."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification", "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"] :
      contains(keys(var.tags), key) && trimspace(lookup(var.tags, key, "")) != ""
    ])
    error_message = "tags must contain non-empty values for all organisation and client-mandated tag keys."
  }

  validation {
    condition = contains([
      "CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"
      ], lookup(var.tags, "cost-center", "")) && lookup(var.tags, "CostCentre", "") == lookup(var.tags, "cost-center", "")
    error_message = "cost-center and CostCentre must match an approved FIN-PLATFORMS cost center."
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
      "Public", "Internal", "Confidential", "Restricted", "PCI (card data)", "PII", "PHI"
      ], lookup(var.tags, "DataClassification", "")) && lookup(var.tags, "DataClassification", "") == lookup(var.tags, "data-classification", "")
    error_message = "DataClassification and data-classification must match an approved classification."
  }
}
