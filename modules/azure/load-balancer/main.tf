locals {
  lb_name = "nwd-${var.platform}-${var.environment}-${var.component}"

  # Mandatory values are validated in var.tags. Include them explicitly in the
  # merge so callers can add workload-specific tags without losing required tags.
  mandatory_tags = {
    for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification"] :
    key => var.tags[key]
  }

  resource_tags = merge(var.tags, local.mandatory_tags, {
    Name = local.lb_name
  })
}

resource "azurerm_lb" "this" {
  name                = local.lb_name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"
  tags                = local.resource_tags

  frontend_ip_configuration {
    name                          = "private-frontend"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
    zones                         = var.zones
  }
}

resource "azurerm_lb_backend_address_pool" "this" {
  name            = "backend-pool"
  loadbalancer_id = azurerm_lb.this.id
}

resource "azurerm_lb_probe" "this" {
  name            = "health-probe"
  loadbalancer_id = azurerm_lb.this.id
  protocol        = var.probe_protocol
  port            = var.probe_port
  request_path    = var.probe_protocol == "Https" ? var.probe_path : null
}

resource "azurerm_lb_rule" "this" {
  name                           = "load-balancing-rule"
  loadbalancer_id                = azurerm_lb.this.id
  protocol                       = var.protocol
  frontend_port                  = var.frontend_port
  backend_port                   = var.backend_port
  frontend_ip_configuration_name = "private-frontend"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.this.id]
  probe_id                       = azurerm_lb_probe.this.id
  disable_outbound_snat          = true
  enable_tcp_reset               = true
  load_distribution              = "Default"
  idle_timeout_in_minutes        = var.idle_timeout_in_minutes
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "${local.lb_name}-diagnostics"
  target_resource_id         = azurerm_lb.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id
  log_analytics_destination_type = "Dedicated"

  enabled_log {
    category = "LoadBalancerAlertEvent"
  }

  enabled_log {
    category = "LoadBalancerProbeHealthStatus"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}
