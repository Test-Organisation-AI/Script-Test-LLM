locals {
  # Client naming convention: nwd-<platform>-<env>[-<component>].
  vm_name = lower(join("-", compact([
    "nwd",
    var.business_platform,
    var.environment,
    var.component
  ])))

  # The organisation's declared region is US, while the approved Azure
  # locations and personal-data rule permit only European locations.
  organisation_regions = ["us"]
  approved_locations   = ["westeurope", "northeurope"]

  retention_by_service_class = {
    Bronze = 7
    Silver = 30
    Gold   = 90
  }

  resource_tags = merge(var.tags, {
    for key in ["Owner", "CostCentre", "Environment", "Application", "BusinessUnit", "DataClassification", "cost-center", "owner", "environment", "business-platform", "data-classification", "service-class"] :
    key => var.tags[key]
  })
}

resource "azurerm_network_interface" "this" {
  name                = "${local.vm_name}-nic"
  location            = var.location
  resource_group_name = var.resource_group_name

  enable_accelerated_networking = var.enable_accelerated_networking

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
    # No public IP is attached. The supplied subnet must be in the approved
    # hub-and-spoke network and have the required routing and security rules.
  }

  tags = local.resource_tags
}

resource "azurerm_linux_virtual_machine" "this" {
  name                = local.vm_name
  computer_name       = substr(local.vm_name, 0, 64)
  location            = var.location
  resource_group_name = var.resource_group_name
  size                = var.vm_size
  zone                = var.availability_zone

  network_interface_ids = [azurerm_network_interface.this.id]

  admin_username                  = var.admin_username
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

  identity {
    type = "SystemAssigned"
  }

  os_disk {
    name                   = "${local.vm_name}-os"
    caching                = "ReadWrite"
    storage_account_type   = var.os_disk_storage_account_type
    disk_encryption_set_id = var.disk_encryption_set_id
  }

  source_image_id = var.source_image_id

  boot_diagnostics {
    # Azure-managed boot diagnostics; no storage account credentials are used.
  }

  tags = local.resource_tags
}

# The image supplied by the caller must already contain the Rapid7 and
# approved log agents, as required by the hardened-image build process.
resource "azurerm_virtual_machine_extension" "azure_monitor_agent" {
  name                       = "AzureMonitorLinuxAgent"
  virtual_machine_id         = azurerm_linux_virtual_machine.this.id
  publisher                  = "Microsoft.Azure.Monitor"
  type                       = "AzureMonitorLinuxAgent"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
  automatic_upgrade_enabled  = true
  tags                       = local.resource_tags
}

resource "azurerm_monitor_data_collection_rule_association" "this" {
  name                    = "${local.vm_name}-dcr"
  target_resource_id      = azurerm_linux_virtual_machine.this.id
  data_collection_rule_id = var.data_collection_rule_id
  description             = "Attach the centrally managed DCR for approved monitoring and Sentinel forwarding."
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "${local.vm_name}-diagnostics"
  target_resource_id         = azurerm_linux_virtual_machine.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_metric {
    category = "AllMetrics"
  }
}

resource "azurerm_backup_protected_vm" "this" {
  resource_group_name = var.recovery_vault_resource_group_name
  recovery_vault_name = var.recovery_vault_name
  source_vm_id        = azurerm_linux_virtual_machine.this.id
  backup_policy_id    = var.backup_policy_id
}

# A VM-level lock prevents accidental deletion. It does not replace the
# separate recovery vault's immutability and access controls.
resource "azurerm_management_lock" "this" {
  name       = "${local.vm_name}-delete-protection"
  scope      = azurerm_linux_virtual_machine.this.id
  lock_level = "CanNotDelete"
  notes      = "Deletion protection required by the service-class control."
}
