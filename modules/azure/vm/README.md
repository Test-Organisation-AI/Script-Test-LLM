# Azure Virtual Machine module

Creates one hardened Linux VM in an existing Azure workload resource group and private spoke subnet. The VM is built from a caller-provided hardened image, has no public IP, uses SSH public-key authentication, host and managed-disk encryption, secure boot, vTPM, platform-managed patch assessment/installation, Azure Monitor guest collection, Azure Backup protection, and a deletion lock for Silver and Gold service classes.

## Prerequisites and integration

The caller configures the AzureRM provider and authenticates through the approved Entra ID workload identity federation/OIDC flow; this module contains no provider block or credentials. Deploy into the subscription for the selected business platform and environment, under its environment management group. Pass IDs for the existing spoke subnet, NSG, customer-managed Disk Encryption Set, Log Analytics workspace, and Recovery Services vault/policy. The network must be hub-connected, use the approved hub firewall/forced egress, and provide administrative access through the enterprise bastion and CyberArk. This module does not create landing-zone resources, keys, Sentinel, network infrastructure, golden images, or a backup vault.

## Naming, region, and tags

Names are generated in `locals` using `nwd-<platform>-<env>[-<component>]`; the VM and supporting resources use the generated name with a suffix where needed. `client_id` is fixed to `nwd`. The Azure region input accepts only `westeurope` or `northeurope`. For the organisation's EU residency requirement, the geography `EU` maps to those two Azure regions; `US` is not approved for this deployment. The approved region rule is applied independently of the broader organisation region list.

Every resource receives the supplied `tags` plus generated `Name` and `ClientId`. `tags` must include the organisation's mandatory `Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, and `DataClassification` keys, plus client-standard `ServiceClass` and `BusinessPlatform`. The module checks that `CostCentre` matches the selected platform, and that the classification and service-class tag values match their corresponding inputs.

## Service class and resilience

Select a service class and supply its matching existing backup policy: Bronze retains backups 7 days, Silver 30 days, and Gold 90 days. Production requires Silver or Gold. Silver and Gold require a VM availability zone and receive a `CanNotDelete` management lock. A single zonal VM is not a multi-zone design; a workload requiring zone redundancy or the Gold availability target needs a separate architecture, such as a VM scale set or other multi-instance pattern. Confirm that the chosen SKU, image, and zone are supported together. Restore-test schedules, immutable backup-copy configuration, and the separate backup-subscription controls are managed by the existing platform backup service, not created here.

## Inputs

| Name | Description |
|---|---|
| `client_id` | Approved client naming identifier; fixed to `nwd`. |
| `platform` | Approved business-platform code: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | Approved organisation environment. |
| `component` | Name component appended to the client/platform/environment prefix. |
| `location` | Azure region, restricted to `westeurope` or `northeurope`. |
| `resource_group_name` | Existing workload resource group. |
| `subnet_id` | Existing private hub-and-spoke subnet ID. |
| `network_security_group_id` | Existing least-privilege NSG ID. |
| `size` | VM SKU, subject to platform quota and cost controls. |
| `availability_zone` | Required for Silver/Gold; nullable for Bronze. |
| `hardened_image_id` | Existing approved CIS-benchmarked Linux image ID. |
| `golden_image_has_required_agents` | Confirmation that the image contains required Rapid7 and log agents. |
| `admin_username` | Non-root Linux administrator name. |
| `admin_ssh_public_key` | SSH public key only; never provide private key material. |
| `disk_encryption_set_id` | Existing customer-managed Disk Encryption Set ID. |
| `os_disk_storage_account_type` | Managed disk SKU. |
| `data_classification` | Approved workload classification. |
| `service_class` | Bronze, Silver, or Gold. |
| `backup_vault_resource_group_name` | Existing backup vault resource group. |
| `backup_recovery_vault_name` | Existing Azure Recovery Services vault. |
| `backup_policy_id` | Existing policy corresponding to the service class. |
| `log_analytics_workspace_id` | Existing central workspace connected to Sentinel. |
| `tags` | Required organization/client tag map. |

## Outputs

`virtual_machine_id`, `virtual_machine_name`, `network_interface_id`, `system_assigned_identity_principal_id`, and `data_collection_rule_id`.

## Rules and patterns applied

- `LOC-Azure`, `CLI-021`: restrict Azure location to the two approved EU regions; the module does not permit US deployment.
- `CLI-001`, `LZ-ORG-04`: use the fixed `nwd` client identifier and `nwd-platform-environment-component` name construction.
- `CLI-007`, `CLI-008`, `LZ-IAM-01`, `LZ-IAM-03`, `LZ-IAM-05`, `LZ-IAM-06`, `CTL-ID-001`: use caller-configured Entra/OIDC identity, SSH public-key access, no password authentication, and document bastion/CyberArk/PIM as required external controls. No static credentials are created.
- `CLI-009`, `CLI-010`, `LZ-NET-01`, `LZ-NET-03`, `LZ-NET-04`, `LZ-NET-05`, `LZ-NET-06`, `CTL-NET-001`: attach only to a supplied private spoke subnet and NSG; no public IP is created. Hub firewall, ExpressRoute/VPN, WAF, bastion, and environment route separation remain landing-zone responsibilities.
- `CLI-012`, `LZ-KEY-01`, `LZ-KEY-02`, `CTL-ENC-001`: require an existing customer-managed Disk Encryption Set, enable host encryption, secure boot, and vTPM. Key Vault ownership, purge protection, and 365-day key rotation must be enforced on the supplied key infrastructure.
- `CLI-013`: require confirmation the golden image includes the Rapid7 agent; connector and service-side integration are external.
- `CLI-014`, `LZ-LOG-01`, `LZ-LOG-02`, `LZ-LOG-03`, `CTL-LOG-001`: install Azure Monitor Agent and collect guest performance and syslog to the supplied central workspace. Sentinel connection and 90-day hot/one-year archive retention are workspace/platform configuration responsibilities.
- `CLI-016`, `LZ-OPS-01`, `CTL-OPS-001`: ServiceNow CI registration and support ownership are deployment-process requirements; this resource module does not integrate with ServiceNow.
- `CLI-017`, `LZ-BCK-01`, `LZ-BCK-02`, `LZ-BCK-03`, `LZ-BCK-04`, `CTL-BCK-001`: protect the VM using the supplied Azure Backup vault and service-class policy; immutable copy and restore exercises must be configured and operated by the backup platform.
- `CLI-018`, `LZ-FIN-02`, `CTL-FIN-001`, `FIN-PLATFORMS`: validate mandatory tag keys and the platform-specific `CostCentre`; require matching `BusinessPlatform`, `DataClassification`, and `ServiceClass` tags. Budgets, quotas, and finance approvals remain platform controls.
- `CLI-020`: validate data classification against the organisation's approved classification values; Confidential, PII, and PCI-classified deployments use the required customer-managed disk encryption input.
- `CLI-022`, `CLI-023`, `LZ-OPS-03`: this module is Terraform; callers must use reviewed pipeline deployments and encrypted, locked, versioned per-environment remote state. Backend configuration is outside this module.
- `CLI-024`, `CLI-025`: document Cloud Platform Operations support and Cloud Design Authority review as operational/design prerequisites.
- `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, `POL-SLA-01`, `LZ-BCK-03`, `CTL-BCK-001`: map service class to the expected backup policy input; production is limited to Silver/Gold, and Silver/Gold require a zone and deletion lock.
- `LZ-ORG-01`, `LZ-ORG-02`, `LZ-ORG-03`, `LZ-SEC-01`, `LZ-SEC-02`, `LZ-SEC-03`, `LZ-SEC-04`, `LZ-FIN-01`, `LZ-OPS-02`: rely on subscription/management-group, policy, Defender, Rapid7, patching, and budget controls provisioned by the Azure landing zone; these account/subscription-level services are not resources in this module.
- `APR-01`, `APR-02`, `APR-03`, `APR-04`, `APR-05`, `APR-06`: approvals are documented workflow requirements, not infrastructure settings.
- Baseline pattern `PAT-014`: follow its VM-based compute security intent by using segregated networking, private access, hardened-image inputs, and caller-managed OS patching/monitoring controls. This module creates one VM, not the full three-tier application pattern.
- `FRAMEWORKS`: align to the specified CIS Azure benchmark, CIS Controls, ISO 27001, and GDPR through the hardened image and landing-zone controls; compliance certification is not asserted by this module.

## Example

```hcl
module "vm" {
  source = "./modules/azure-vm"

  platform                        = "fin"
  environment                     = "Development"
  component                       = "ledger"
  location                        = "westeurope"
  resource_group_name             = azurerm_resource_group.workload.name
  subnet_id                       = var.private_subnet_id
  network_security_group_id       = var.workload_nsg_id
  size                            = "Standard_D2s_v5"
  hardened_image_id               = var.hardened_image_id
  golden_image_has_required_agents = true
  admin_username                  = "vmadmin"
  admin_ssh_public_key            = var.admin_ssh_public_key
  disk_encryption_set_id          = var.disk_encryption_set_id
  data_classification             = "Internal"
  service_class                   = "Silver"
  availability_zone               = "1"
  backup_vault_resource_group_name = var.backup_vault_resource_group_name
  backup_recovery_vault_name      = var.backup_recovery_vault_name
  backup_policy_id                = var.silver_backup_policy_id
  log_analytics_workspace_id      = var.log_analytics_workspace_id

  tags = {
    Owner             = "Finance Platform"
    CostCentre        = "CC-1100"
    Environment       = "Development"
    Application       = "Ledger"
    BusinessUnit      = "Finance"
    DataClassification = "Internal"
    ServiceClass      = "Silver"
    BusinessPlatform  = "fin"
  }
}
```

The caller supplies real resource IDs and public key material via its own configuration. Do not put secrets or private keys in Terraform code or state.
