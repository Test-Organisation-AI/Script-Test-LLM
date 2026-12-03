locals {
  environment_slug = lower(replace(var.environment, "/[^a-z0-9]/", ""))
  vm_name          = substr(lower(join("-", [var.client_id, var.platform, local.environment_slug, var.component])), 0, 64)
  nic_name         = substr("${local.vm_name}-nic", 0, 80)

  approved_cost_centres = {
    fin = "CC-1100"
    hr  = "CC-1200"
    eng = "CC-2100"
    mfg = "CC-3200"
    ops = "CC-3100"
    prc = "CC-4100"
    cus = "CC-4200"
    ent = "CC-1300"
  }

  resource_tags = merge(var.tags, {
    Name     = local.vm_name
    ClientId = var.client_id
  })
}

resource "azurerm_network_interface" "this" {
  name                = local.nic_name
  location            = var.location
  resource_group_name = var.resource_group_name

  ip_configuration {
    name                          = "private"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
  }

  tags = local.resource_tags
}

resource "azurerm_network_interface_security_group_association" "this" {
  network_interface_id      = azurerm_network_interface.this.id
  network_security_group_id = var.network_security_group_id
}

resource "azurerm_linux_virtual_machine" "this" {
  name                = local.vm_name
  location            = var.location
  resource_group_name = var.resource_group_name
  size                = var.size
  zone                = var.availability_zone

  network_interface_ids = [azurerm_network_interface.this.id]
  source_image_id       = var.hardened_image_id
  admin_username        = var.admin_username

  disable_password_authentication = true
  provision_vm_agent              = true
  patch_mode                      = "AutomaticByPlatform"
  patch_assessment_mode           = "AutomaticByPlatform"
  encryption_at_host_enabled      = true
  secure_boot_enabled             = true
  vtpm_enabled                    = true

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.admin_ssh_public_key
  }

  os_disk {
    name                   = "${local.vm_name}-os"
    caching                = "ReadWrite"
    storage_account_type   = var.os_disk_storage_account_type
    disk_encryption_set_id = var.disk_encryption_set_id
  }

  identity {
    type = "SystemAssigned"
  }

  tags = local.resource_tags

  lifecycle {
    precondition {
      condition     = var.environment != "Production" || contains(["Silver", "Gold"], var.service_class)
      error_message = "Production deployments must use the Silver or Gold service class."
    }

    precondition {
      condition     = var.service_class == "Bronze" || var.availability_zone != null
      error_message = "Silver and Gold deployments must specify an availability zone. A single VM does not by itself provide multi-zone redundancy."
    }

    precondition {
      condition     = lookup(var.tags, "CostCentre", "") == local.approved_cost_centres[var.platform]
      error_message = "The CostCentre tag must match the approved cost center for the selected business platform."
    }

    precondition {
      condition     = lookup(var.tags, "ServiceClass", "") == var.service_class
      error_message = "The ServiceClass tag must match service_class."
    }

    precondition {
      condition     = lookup(var.tags, "BusinessPlatform", "") == var.platform
      error_message = "The BusinessPlatform tag must match platform."
    }

    precondition {
      condition     = lookup(var.tags, "DataClassification", "") == var.data_classification
      error_message = "The DataClassification tag must match data_classification."
    }

    precondition {
      condition     = var.golden_image_has_required_agents
      error_message = "The approved hardened image must include the required vulnerability and logging agents before deployment."
    }
  }
}

resource "azurerm_virtual_machine_extension" "azure_monitor_agent" {
  name                       = "AzureMonitorLinuxAgent"
  virtual_machine_id         = azurerm_linux_virtual_machine.this.id
  publisher                  = "Microsoft.Azure.Monitor"
  type                       = "AzureMonitorLinuxAgent"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
  settings                   = "{}"
}

resource "azurerm_monitor_data_collection_rule" "this" {
  name                = "${local.vm_name}-dcr"
  location            = var.location
  resource_group_name = var.resource_group_name
  kind                = "Linux"

  destinations {
    log_analytics {
      name                  = "central-workspace"
      workspace_resource_id = var.log_analytics_workspace_id
    }
  }

  data_flow {
    streams      = ["Microsoft-Perf"]
    destinations = ["central-workspace"]
  }

  data_flow {
    streams      = ["Microsoft-Syslog"]
    destinations = ["central-workspace"]
  }

  data_sources {
    performance_counter {
      name                          = "linux-performance"
      streams                       = ["Microsoft-Perf"]
      sampling_frequency_in_seconds = 60
      counter_specifiers            = ["\\Processor(_Total)\\% Processor Time", "\\Memory\\Available MBytes", "\\LogicalDisk(_Total)\\% Used Space"]
    }

    syslog {
      name           = "linux-syslog"
      streams        = ["Microsoft-Syslog"]
      facility_names = ["auth", "authpriv", "cron", "daemon", "kern", "syslog", "user"]
      log_levels     = ["Info", "Notice", "Warning", "Error", "Critical", "Alert", "Emergency"]
    }
  }

  tags = local.resource_tags
}

resource "azurerm_monitor_data_collection_rule_association" "this" {
  name                    = "${local.vm_name}-dcr-association"
  target_resource_id      = azurerm_linux_virtual_machine.this.id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.this.id
  description             = "Collect Linux guest performance and syslog data."
}

resource "azurerm_backup_protected_vm" "this" {
  resource_group_name = var.backup_vault_resource_group_name
  recovery_vault_name = var.backup_recovery_vault_name
  source_vm_id        = azurerm_linux_virtual_machine.this.id
  backup_policy_id    = var.backup_policy_id
}

resource "azurerm_management_lock" "delete_protection" {
  count      = var.service_class == "Bronze" ? 0 : 1
  name       = "${local.vm_name}-delete-protection"
  scope      = azurerm_linux_virtual_machine.this.id
  lock_level = "CanNotDelete"
  notes      = "Deletion protection for ${var.service_class} service-class workloads. Remove only through the approved change process."
}
