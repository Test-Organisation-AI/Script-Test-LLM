# Azure VM backup module

Creates an Azure Recovery Services vault, a daily Azure VM backup policy, and protection for one existing VM. The vault is deployed in an approved EU Azure location, uses zone-redundant storage, customer-managed key encryption, locked immutability, soft delete, and diagnostics sent to the central Log Analytics workspace.

## Prerequisites and integration boundaries

The caller must provide an existing resource group, VM ID, Key Vault key ID, and central Log Analytics workspace ID. The vault's system-assigned identity must be granted the Azure Key Vault permissions required for customer-managed encryption before deployment. The workspace must be connected to Microsoft Sentinel to satisfy the central SIEM destination. Its 90-day hot retention and one-year archive policy are configured outside this module.

This module does not create subscriptions, management groups, a landing zone, a Key Vault or key, the VM, a Log Analytics workspace, Sentinel, or a separate backup subscription/vault. Configure the immutable secondary copy, restore-test schedule and records, ServiceNow failure alerts/CMDB integration, key rotation policy, and two-person deletion authorization through the applicable platform services and operational workflows. No `existing_modules` were supplied; pass IDs for these externally managed dependencies as inputs.

The vault is explicitly configured with `immutability_state = "Locked"`. Locking is an irreversible security decision for the vault and should be confirmed with the Azure platform/security owners before applying.

## Inputs

| Name | Required | Description |
|---|---:|---|
| `location` | No | Azure region; defaults to `westeurope` and is restricted to `westeurope` or `northeurope`. |
| `resource_group_name` | Yes | Existing resource group for the vault and backup policy. |
| `platform` | Yes | Client platform code: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | Yes | One of Development, Staging / UAT, Production, Test, or Disaster recovery. |
| `component` | Yes | Short component name used in resource naming. |
| `virtual_machine_id` | Yes | ID of the existing VM to protect. |
| `key_vault_key_id` | Yes | Customer-managed Key Vault key ID. |
| `log_analytics_workspace_id` | Yes | Central workspace ID connected to Sentinel. |
| `service_class` | Yes | Bronze, Silver, or Gold; controls daily retention. Production permits only Silver or Gold. |
| `data_classification` | Yes | Public, Internal, Confidential, PII, or PCI (card data). |
| `tags` | Yes | Map containing required organisation and client tags, including approved cost center and matching module-input values. |
| `backup_time_utc` | No | Daily backup start time in UTC; defaults to `23:00`. |

The backup policy retention is 7 days for Bronze, 30 days for Silver, and 90 days for Gold. Azure VM backup in this module uses a daily schedule; see the warnings regarding service-class RPO objectives.

## Outputs

| Name | Description |
|---|---|
| `vault_id` | Recovery Services vault ID. |
| `vault_name` | Generated vault name. |
| `backup_policy_id` | Backup policy ID. |
| `protected_vm_id` | VM protection resource ID. |

## Naming, location, and tags

The vault name follows the client convention `nwd-<platform>-<env>[-<component>]`, with the environment converted to a lowercase hyphenated slug and the result limited to 50 characters. The `location` variable is limited to Azure-approved `westeurope` and `northeurope`; this maps the organisation's EU residency requirement to the confirmed Azure locations. US locations are not accepted for this module because the confirmed Azure location rule and personal-data rule restrict deployment to the EU.

The vault receives the `tags` map. Validation requires the organisation-mandated keys (`Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, `DataClassification`) and client tag keys (`owner`, `cost-center`, `environment`, `business-platform`, `data-classification`, `service-class`). Cost center values must be one of the approved FIN-PLATFORMS codes, and class, environment, classification, and platform values must agree with the module inputs.

## Rules and patterns applied

Client backup, encryption, residency, service-class, finance-tagging, naming, logging, and operational requirements are enforced where this module controls the Azure resource. Items requiring a separate subscription, enterprise policy, key configuration, monitoring workflow, or approval process are documented as integration prerequisites, not represented as resources created here. Gold's 15-minute RPO, scheduled restore tests, cross-region failover, separate-subscription immutable copy, and two-person deletion authorization are not delivered by this VM backup policy alone.

The module follows baseline patterns PAT-026 (zone-redundant resilience), PAT-029 (encrypted, immutable scheduled backups), PAT-042 (centralized logging), and PAT-043 (mandatory FinOps tagging). Client-specific patterns were not supplied.

## Usage

```hcl
module "vm_backup" {
  source = "./modules/azure-vm-backup"

  location                  = "westeurope"
  resource_group_name       = "existing-workload-rg"
  platform                  = "fin"
  environment               = "Production"
  component                 = "payments"
  virtual_machine_id        = azurerm_linux_virtual_machine.workload.id
  key_vault_key_id          = var.backup_vault_key_id
  log_analytics_workspace_id = var.central_log_analytics_workspace_id
  service_class             = "Gold"
  data_classification       = "PII"

  tags = {
    Owner              = "Payments Platform"
    CostCentre         = "CC-1100"
    Environment        = "Production"
    Application        = "Payments"
    BusinessUnit       = "Finance"
    DataClassification = "PII"
    owner              = "Payments Platform"
    cost-center        = "CC-1100"
    environment        = "production"
    business-platform  = "fin"
    data-classification = "PII"
    service-class      = "Gold"
  }
}
```

The caller configures the Azure provider and Terraform backend. Follow the client requirement for per-environment encrypted, locked, versioned state and the approved CI/CD and identity-federation workflow; do not place credentials in this module or its inputs.
