variable "region" {
  description = "AWS provider region for the caller; restricted to the client's approved AWS locations. Configure the AWS provider with the same value."
  type        = string
  default     = "eu-west-2"

  validation {
    condition     = contains(["eu-west-2", "eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-2, eu-west-1 or eu-central-1, as approved for this AWS estate."
  }
}

variable "approved_regions" {
  description = "Regions permitted by the attached Organizations SCP. Keep this aligned with the client's approved AWS locations."
  type        = list(string)
  default     = ["eu-west-2", "eu-west-1", "eu-central-1"]

  validation {
    condition     = length(var.approved_regions) > 0 && alltrue([for r in var.approved_regions : contains(["eu-west-2", "eu-west-1", "eu-central-1"], r)])
    error_message = "approved_regions must contain one or more of eu-west-2, eu-west-1 and eu-central-1 only."
  }
}

variable "platform" {
  description = "Business platform slug used in the client resource/account naming convention."
  type        = string
  default     = "ent"

  validation {
    condition     = contains(["fin", "hr", "eng", "mfg", "ops", "prc", "cus", "ent"], var.platform)
    error_message = "platform must be one of fin, hr, eng, mfg, ops, prc, cus, or ent."
  }
}

variable "environments" {
  description = "Environment OUs to create under the Organizations root. Development and Test share a non-production account per the client decision; this module creates distinct environment OUs, not accounts."
  type        = list(string)
  default     = ["Development", "Staging / UAT", "Production", "Test", "Disaster recovery"]

  validation {
    condition     = length(var.environments) > 0 && length(distinct(var.environments)) == length(var.environments)
    error_message = "environments must contain at least one unique environment name."
  }
}

variable "tags" {
  description = "Tags applied to the OUs and SCP. Include the organisation's required tags and client landing-zone tag keys."
  type        = map(string)
  default = {
    Owner             = "unassigned"
    CostCentre        = "CC-1300"
    Environment       = "Development"
    Application       = "unassigned"
    BusinessUnit      = "unassigned"
    DataClassification = "Internal"
    cost-center       = "CC-1300"
    owner             = "unassigned"
    environment       = "Development"
    business-platform = "ent"
    data-classification = "Internal"
    service-class     = "Silver"
  }

  validation {
    condition = alltrue([
      for key in [
        "Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification",
        "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"
      ] : contains(keys(var.tags), key)
    ])
    error_message = "tags must include all organisation-mandated and client-required tag keys."
  }

  validation {
    condition     = contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "CostCentre", "")) && contains(["CC-1100", "CC-1200", "CC-2100", "CC-3200", "CC-3100", "CC-4100", "CC-4200", "CC-1300"], lookup(var.tags, "cost-center", ""))
    error_message = "CostCentre and cost-center must use a cost center approved by FIN-PLATFORMS."
  }
}
