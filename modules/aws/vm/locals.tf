locals {
  name_base = lower("${var.tenant_id}-${var.platform}-${var.environment}")
  name      = var.name != null ? var.name : local.name_base

  mandatory_tag_values = {
    Owner             = var.owner
    CostCentre        = var.cost_centre
    Environment       = var.environment
    Application       = var.application
    BusinessUnit      = var.business_unit
    DataClassification = var.data_classification
  }

  tags = merge(local.mandatory_tag_values, var.tags)
}
