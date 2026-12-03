variable "client_identifier" {
  description = "Client identifier used in the resource name; ACME's approved identifier is nwd."
  type        = string
  default     = "nwd"

  validation {
    condition     = var.client_identifier == "nwd"
    error_message = "client_identifier must be nwd, as required by the client naming standard."
  }
}

variable "platform" {
  description = "Business platform short ID used in the resource name."
  type        = string

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environment" {
  description = "Deployment environment, used in the resource name and validated for production service-class policy."
  type        = string

  validation {
    condition     = contains(["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"], var.environment)
    error_message = "environment must be an environment approved by the organisation."
  }
}

variable "component" {
  description = "Resource-name component; defaults to bastion."
  type        = string
  default     = "bastion"

  validation {
    condition     = can(regex("^[a-zA-Z0-9]+(-[a-zA-Z0-9]+)*$", var.component))
    error_message = "component must contain only letters, numbers, and single hyphen separators."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group in the appropriate platform and environment subscription."
  type        = string
}

variable "location" {
  description = "Azure location for Bastion. Approved locations are westeurope and northeurope."
  type        = string

  validation {
    condition     = contains(["westeurope", "northeurope"], lower(var.location))
    error_message = "location must be westeurope or northeurope."
  }
}

variable "subnet_id" {
  description = "ID of the existing AzureBastionSubnet in the hub or approved spoke network."
  type        = string
}

variable "subnet_name" {
  description = "Subnet name, required to verify use of Azure's reserved Bastion subnet name."
  type        = string
  default     = "AzureBastionSubnet"

  validation {
    condition     = var.subnet_name == "AzureBastionSubnet"
    error_message = "The subnet name must be AzureBastionSubnet."
  }
}

variable "private_only" {
  description = "Deploy Bastion without public IP connectivity. Requires the existing subnet and Azure platform to support private-only Bastion."
  type        = bool
  default     = true
}

variable "public_ip_address_id" {
  description = "Existing Standard static public IP ID, required only when private_only is false."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition     = var.private_only || (var.public_ip_address_id != null && trimspace(var.public_ip_address_id) != "")
    error_message = "public_ip_address_id must be set when private_only is false."
  }
}

variable "service_class" {
  description = "Client service class. Gold and Silver are permitted in production; Bronze is not. Also determines zone count, deletion lock, and the documented backup-retention class."
  type        = string

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }

  validation {
    condition     = var.environment != "Production" || contains(["Silver", "Gold"], var.service_class)
    error_message = "Production workloads must use Silver or Gold service class."
  }
}

variable "availability_zones" {
  description = "Azure availability-zone identifiers, ordered for use by the service-class mapping (1 zone for Bronze, 2 for Silver, 3 for Gold). Confirm zone support in the selected location."
  type        = list(string)
  default     = ["1", "2", "3"]

  validation {
    condition     = length(var.availability_zones) >= lookup({ Bronze = 1, Silver = 2, Gold = 3 }, var.service_class, 3) && length(distinct(var.availability_zones)) == length(var.availability_zones)
    error_message = "availability_zones must contain enough distinct zone IDs for the selected service class."
  }
}

variable "scale_units" {
  description = "Azure Bastion Standard scale units."
  type        = number
  default     = 2

  validation {
    condition     = var.scale_units >= 2 && var.scale_units <= 50 && floor(var.scale_units) == var.scale_units
    error_message = "scale_units must be a whole number from 2 through 50."
  }
}

variable "log_analytics_workspace_id" {
  description = "Resource ID of the central Log Analytics workspace connected to Microsoft Sentinel."
  type        = string
}

variable "tags" {
  description = "Resource tags. Must include the organisation's mandatory tag keys; client-standard tag aliases and service-class are added by the module."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification"] :
      contains(keys(var.tags), key) && trimspace(lookup(var.tags, key, "")) != ""
    ])
    error_message = "tags must contain non-empty Owner, CostCentre, Environment, Application, BusinessUnit, and DataClassification values."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "CostCentre", ""))
    error_message = "tags.CostCentre must be an approved business-platform cost center."
  }

  validation {
    condition = lookup(var.tags, "CostCentre", "") == lookup({
      fin = "CC-1100"
      hr  = "CC-1200"
      eng = "CC-2100"
      mfg = "CC-3200"
      ops = "CC-3100"
      prc = "CC-4100"
      cus = "CC-4200"
      ent = "CC-1300"
    }, var.platform, "")
    error_message = "tags.CostCentre must match the cost center assigned to platform."
  }
}
