variable "client_id" {
  description = "Client identifier used in resource names; the approved client identifier is nwd."
  type        = string
  default     = "nwd"

  validation {
    condition     = var.client_id == "nwd"
    error_message = "client_id must be the approved client identifier nwd."
  }
}

variable "platform" {
  description = "Business platform code used in the resource name and cost-center validation."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Deployment environment; Production naming is rendered as production."
  type        = string

  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be an organisation-approved environment."
  }
}

variable "component" {
  description = "Short component identifier appended to the nwd-platform-environment name."
  type        = string
  default     = "vm"

  validation {
    condition     = can(regex("^[A-Za-z0-9-]{1,20}$", var.component))
    error_message = "component must be 1-20 letters, numbers, or hyphens."
  }
}

variable "location" {
  description = "Azure region; restricted to westeurope or northeurope by LOC-Azure and the EU residency requirement."
  type        = string

  validation {
    condition     = contains(["westeurope", "northeurope"], lower(var.location))
    error_message = "location must be westeurope or northeurope."
  }
}

variable "resource_group_name" {
  description = "Name of an existing workload resource group in the selected region and the correct platform/environment subscription."
  type        = string
}

variable "subnet_id" {
  description = "ID of an existing private spoke subnet connected to the approved hub network."
  type        = string
}

variable "network_security_group_id" {
  description = "ID of an existing least-privilege NSG for the private VM subnet/interface."
  type        = string
}

variable "size" {
  description = "Azure VM size; select within the platform subscription's approved quota and budget."
  type        = string
}

variable "availability_zone" {
  description = "Availability zone in the selected region. Required for Silver and Gold; availability depends on VM size and region support."
  type        = string
  default     = null
  nullable    = true
}

variable "hardened_image_id" {
  description = "Resource ID of the approved CIS-benchmarked Linux golden image."
  type        = string
}

variable "golden_image_has_required_agents" {
  description = "Set true only after validating the approved image contains the Rapid7 vulnerability agent and required log agent."
  type        = bool
}

variable "admin_username" {
  description = "Non-root Linux administrator account name; access must be granted through the enterprise bastion and privileged-access process."
  type        = string
}

variable "admin_ssh_public_key" {
  description = "SSH public key for the administrator account. Supply public key material only; do not pass a private key or password."
  type        = string
}

variable "disk_encryption_set_id" {
  description = "Resource ID of an existing customer-managed Disk Encryption Set backed by the security-owned Azure Key Vault key."
  type        = string
}

variable "os_disk_storage_account_type" {
  description = "Managed OS disk storage SKU."
  type        = string
  default     = "Premium_LRS"

  validation {
    condition     = contains(["Premium_LRS", "StandardSSD_LRS", "Standard_LRS"], var.os_disk_storage_account_type)
    error_message = "Use a supported managed disk storage SKU."
  }
}

variable "data_classification" {
  description = "Workload classification used for the mandatory DataClassification tag and encryption posture."
  type        = string

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)"], var.data_classification)
    error_message = "data_classification must be an organisation-approved classification."
  }
}

variable "service_class" {
  description = "Service class controlling production eligibility, backup policy input, zone requirement, and deletion protection."
  type        = string

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }
}

variable "backup_vault_resource_group_name" {
  description = "Resource group name of the existing Azure Recovery Services vault in the designated backup subscription."
  type        = string
}

variable "backup_recovery_vault_name" {
  description = "Name of the existing Azure Recovery Services vault; use the approved separate backup subscription and immutable-copy design."
  type        = string
}

variable "backup_policy_id" {
  description = "ID of the existing Azure Backup policy for this service class (Bronze 7 days, Silver 30 days, Gold 90 days)."
  type        = string
}

variable "log_analytics_workspace_id" {
  description = "Resource ID of the central Log Analytics workspace connected to Microsoft Sentinel and configured for client retention."
  type        = string
}

variable "tags" {
  description = "Resource tags, including all organisation-mandated keys plus ServiceClass and BusinessPlatform."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification", "ServiceClass", "BusinessPlatform"] : contains(keys(var.tags), key)
    ])
    error_message = "tags must include Owner, CostCentre, Environment, Application, BusinessUnit, DataClassification, ServiceClass, and BusinessPlatform."
  }

  validation {
    condition     = alltrue([for value in values(var.tags) : trimspace(value) != ""])
    error_message = "Tag values must not be empty."
  }
}
