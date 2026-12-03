variable "platform" {
  description = "Business platform short code used in the client naming convention, for example fin, hr, or eng."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.platform))
    error_message = "platform must contain only lowercase letters and digits."
  }
}

variable "environment" {
  description = "Environment name token used in the resource name: dev, stg, prod, test, or dr."
  type        = string

  validation {
    condition     = contains(["dev", "stg", "prod", "test", "dr"], var.environment)
    error_message = "environment must be one of dev, stg, prod, test, or dr."
  }
}

variable "component" {
  description = "Resource-name component appended to nwd-<platform>-<env>."
  type        = string
  default     = "lb"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.component)) && length(var.component) > 0
    error_message = "component must be a non-empty lowercase alphanumeric string, optionally containing hyphens."
  }
}

variable "location" {
  description = "Azure location. Restricted to the approved locations westeurope and northeurope."
  type        = string

  validation {
    condition     = contains(["westeurope", "northeurope"], var.location)
    error_message = "location must be westeurope or northeurope, as required by LOC-Azure and the organisation data-residency setting."
  }
}

variable "resource_group_name" {
  description = "Name of the existing workload resource group in the platform and environment subscription."
  type        = string
}

variable "subnet_id" {
  description = "ID of the existing private spoke subnet for the load balancer frontend."
  type        = string
}

variable "log_analytics_workspace_id" {
  description = "Resource ID of the central Log Analytics workspace that forwards relevant logs to Microsoft Sentinel."
  type        = string
}

variable "service_class" {
  description = "Client service class. Bronze is non-production only; Silver and Gold are permitted in production and require zonal deployment."
  type        = string

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], var.service_class)
    error_message = "service_class must be Bronze, Silver, or Gold."
  }

  validation {
    condition     = var.environment != "prod" || contains(["Silver", "Gold"], var.service_class)
    error_message = "Production must use Silver or Gold service class (POL-SLA-01); Bronze is not permitted in production."
  }
}

variable "zones" {
  description = "Availability zones for the private frontend. Silver and Gold require at least two zones; the default deploys across three zones."
  type        = list(string)
  default     = ["1", "2", "3"]

  validation {
    condition     = length(distinct(var.zones)) == length(var.zones) && alltrue([for zone in var.zones : contains(["1", "2", "3"], zone)])
    error_message = "zones must contain unique Azure availability zone numbers from 1, 2, and 3."
  }

  validation {
    condition     = contains(["Bronze"], var.service_class) || length(var.zones) >= 2
    error_message = "Silver and Gold service classes require at least two availability zones."
  }
}

variable "protocol" {
  description = "Frontend/backend load-balancing protocol."
  type        = string
  default     = "Tcp"

  validation {
    condition     = contains(["Tcp", "Udp", "All"], var.protocol)
    error_message = "protocol must be Tcp, Udp, or All."
  }
}

variable "frontend_port" {
  description = "Port exposed on the private frontend."
  type        = number
  default     = 443

  validation {
    condition     = var.frontend_port >= 1 && var.frontend_port <= 65535
    error_message = "frontend_port must be between 1 and 65535."
  }
}

variable "backend_port" {
  description = "Port on the backend instances. Ensure the workload also enforces TLS 1.2 or higher where traffic is sensitive."
  type        = number
  default     = 443

  validation {
    condition     = var.backend_port >= 1 && var.backend_port <= 65535
    error_message = "backend_port must be between 1 and 65535."
  }
}

variable "probe_protocol" {
  description = "Health-probe protocol. HTTP is intentionally not offered; use TCP or HTTPS."
  type        = string
  default     = "Tcp"

  validation {
    condition     = contains(["Tcp", "Https"], var.probe_protocol)
    error_message = "probe_protocol must be Tcp or Https."
  }
}

variable "probe_port" {
  description = "Backend port used by the health probe."
  type        = number
  default     = 443

  validation {
    condition     = var.probe_port >= 1 && var.probe_port <= 65535
    error_message = "probe_port must be between 1 and 65535."
  }
}

variable "probe_path" {
  description = "Path for an HTTPS health probe. Ignored when probe_protocol is Tcp."
  type        = string
  default     = "/"
}

variable "idle_timeout_in_minutes" {
  description = "Idle TCP connection timeout for the load-balancing rule."
  type        = number
  default     = 15

  validation {
    condition     = var.idle_timeout_in_minutes >= 4 && var.idle_timeout_in_minutes <= 100
    error_message = "idle_timeout_in_minutes must be between 4 and 100."
  }
}

variable "tags" {
  description = "Resource tags. Include all organisation-mandated tags and the client financial tags required for platform chargeback."
  type        = map(string)

  validation {
    condition = alltrue([
      for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification", "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"] :
      contains(keys(var.tags), key) && length(trimspace(try(var.tags[key], ""))) > 0
    ])
    error_message = "tags must include non-empty values for Owner, CostCentre, Environment, Application, BusinessUnit, DataClassification, cost-center, owner, environment, business-platform, data-classification, and service-class."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], try(var.tags["cost-center"], ""))
    error_message = "tags[\"cost-center\"] must be an approved FIN-PLATFORMS cost center."
  }

  validation {
    condition     = try(var.tags["CostCentre"], "") == try(var.tags["cost-center"], "")
    error_message = "CostCentre and cost-center tags must contain the same approved cost-center value."
  }

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "PII", "PCI (card data)"], try(var.tags["DataClassification"], ""))
    error_message = "DataClassification must use an organisation-approved data classification."
  }

  validation {
    condition     = contains(["Bronze", "Silver", "Gold"], try(var.tags["service-class"], ""))
    error_message = "tags[\"service-class\"] must be Bronze, Silver, or Gold."
  }
}
