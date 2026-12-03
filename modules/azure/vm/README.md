# Azure Linux VM module

Creates one private Linux virtual machine in an existing Azure resource group and private subnet. It uses an approved hardened image, disables password authentication, assigns a system-managed identity, enables secure boot and vTPM, encrypts the OS disk with a supplied customer-managed Disk Encryption Set, attaches monitoring, enables Azure Backup protection, and places a `CanNotDelete` lock on the VM.

## Important region conflict — deployment blocked

The organisation data declares `regions = ["US"]` and `data_residency = "yes"`. The confirmed Azure location rule permits only `westeurope` and `northeurope`, and the personal-data rule requires EU locations. These requirements have no intersection. The `location` validation deliberately fails for every value until the organisation's region data is reconciled; do not remove or bypass this validation. The module's default location is `westeurope`, but it is not deployable under the current contradictory inputs. Resolve the policy with the client before use.

## Naming and tags

The VM name follows `nwd-<platform>-<environment>[-<component>]`. Taggable resources receive the supplied `tags` map. It must include the organisation's mandatory keys (`Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, `DataClassification`) and the client keys (`cost-center`, `owner`, `environment`, `business-platform`, `data-classification`, `service-class`). The two cost-centre tags must agree and use a FIN-PLATFORMS cost centre. Classification tag values must agree and use a recognised classification. Tags for business platform and service class must agree with their corresponding inputs.

## Inputs

| Name | Description |
|---|---|
| `location` | Azure location; validation currently fails closed because the declared US organisation region conflicts with approved EU locations. |
| `resource_group_name` | Existing resource group name. |
| `business_platform` | One of `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, `ent`. |
| `environment` | Environment component of the resource name. |
| `component` | Optional name suffix; defaults to `vm`. |
| `vm_size` | Azure VM SKU. Check platform quota and supported security features. |
| `availability_zone` | Optional zone `1`, `2`, or `3`; one VM does not provide zone redundancy. |
| `subnet_id` | Existing private subnet ID; no public IP is created. |
| `enable_accelerated_networking` | Whether to enable accelerated networking, if supported. |
| `source_image_id` | Approved hardened Linux image ID; the image must include required security and log agents. |
| `admin_username` | Initial administrator username. |
| `admin_ssh_public_key` | SSH public key only. Never provide a private key or secret in Terraform configuration. |
| `disk_encryption_set_id` | Existing customer-managed Disk Encryption Set ID. |
| `os_disk_storage_account_type` | Managed disk type; defaults to `Premium_LRS`. |
| `data_collection_rule_id` | Centrally governed DCR ID for guest telemetry. |
| `log_analytics_workspace_id` | Central Log Analytics workspace ID. |
| `recovery_vault_name` | Existing Recovery Services vault name in the backup subscription. |
| `recovery_vault_resource_group_name` | Resource group containing that vault. |
| `backup_policy_id` | Existing service-class Azure Backup policy ID. |
| `service_class` | `Bronze`, `Silver`, or `Gold`. |
| `is_production` | Production indicator; production requires Silver or Gold. |
| `backup_retention_days` | Must be 7, 30, or 90 days for Bronze, Silver, or Gold respectively. Confirm the referenced policy actually matches. |
| `tags` | Required organisation and client tag map. |

## Outputs

`vm_id`, `vm_name`, `network_interface_id`, `private_ip_address`, and `system_assigned_identity_principal_id`.

## Usage

```hcl
module "vm" {
  source = "./modules/azure-linux-vm"

  location                         = "westeurope"
  resource_group_name              = var.resource_group_name
  business_platform                = "fin"
  environment                      = "prod"
  component                        = "ledger"
  vm_size                          = "Standard_D4s_v5"
  subnet_id                        = var.private_subnet_id
  source_image_id                  = var.hardened_image_id
  admin_username                   = "platformadmin"
  admin_ssh_public_key             = var.admin_ssh_public_key
  disk_encryption_set_id           = var.disk_encryption_set_id
  data_collection_rule_id          = var.data_collection_rule_id
  log_analytics_workspace_id       = var.log_analytics_workspace_id
  recovery_vault_name              = var.recovery_vault_name
  recovery_vault_resource_group_name = var.recovery_vault_resource_group_name
  backup_policy_id                 = var.gold_backup_policy_id
  service_class                    = "Gold"
  is_production                    = true
  backup_retention_days            = 90

  tags = {
    Owner               = "Application Operations"
    CostCentre          = "CC-1100"
    Environment         = "prod"
    Application         = "ledger"
    BusinessUnit        = "Finance"
    DataClassification  = "PII"
    cost-center         = "CC-1100"
    owner               = "Application Operations"
    environment         = "prod"
    business-platform   = "fin"
    data-classification = "PII"
    service-class       = "Gold"
  }
}
```

The example demonstrates the interface but cannot apply while the region conflict remains. The caller must configure the AzureRM provider and Terraform backend. Use the organisation's encrypted, locked, versioned per-environment Azure Storage state backend and its approved CI/CD identity federation; this module does not configure provider credentials, backend state, subscriptions, resource groups, networks, keys, backup vaults, policies, DCRs, or the Sentinel workspace.

## Rules and patterns applied

- `CLI-001`, `LZ-ORG-04`: client `nwd` naming convention is encoded in the local VM name.
- `CLI-007`, `CLI-008`, `LZ-IAM-01`, `LZ-IAM-03`, `LZ-IAM-05`, `LZ-IAM-06`, `CTL-ID-001`: Azure identity federation, PIM/CyberArk administration, and pipeline OIDC are caller/landing-zone responsibilities; the VM uses a system-assigned managed identity and no password authentication.
- `CLI-009`, `CTL-NET-001`, `PAT-VM-001-R02`: NIC is attached to a supplied subnet and no public IP is created. The caller must provide the approved private/bastion and hub network controls.
- `CLI-010`, `LZ-NET-01`, `LZ-NET-03`, `LZ-NET-04`, `LZ-NET-05`, `LZ-NET-06`: hub-and-spoke, ExpressRoute/VPN, central egress, WAF ingress, and environment segmentation must be provided by the existing network estate; the subnet ID is an input.
- `CLI-012`, `LZ-KEY-01`, `LZ-KEY-02`, `CTL-ENC-001`, `PAT-VM-001-R03`: a customer-managed Disk Encryption Set is required; the caller owns Key Vault protection and yearly rotation. Host encryption is enabled.
- `CLI-013`, `LZ-SEC-03`, `PAT-VM-001-R01`, `PAT-VM-001-R04`, `PAT-VM-001-R05`: require an approved hardened image with Rapid7 and log agents; Azure Update Manager platform patching is enabled. Image provenance, agent installation, CIS validation, and critical-patch deadlines remain image/pipeline controls.
- `CLI-014`, `LZ-SEC-01`, `LZ-SEC-02`, `LZ-LOG-01`, `LZ-LOG-02`, `LZ-LOG-03`, `CTL-LOG-001`: the module requires central DCR and Log Analytics inputs and enables metrics diagnostics. The caller must configure Defender, Sentinel forwarding, log retention (90-day hot and one-year archive), audit routing, and immutable archive controls in the landing zone.
- `CLI-016`, `LZ-OPS-01`, `CTL-OPS-001`: ServiceNow CI registration is a deployment-pipeline/operations prerequisite; it is not created by this resource module.
- `CLI-017`, `LZ-BCK-01`, `LZ-BCK-02`, `LZ-BCK-03`, `LZ-BCK-04`, `CTL-BCK-001`, `PAT-VM-001-R07`: Azure Backup protection is attached to the supplied vault and policy; retention input is validated against class. Separate-subscription immutable vault configuration and restore tests must be managed and verified externally.
- `CLI-018`, `LZ-FIN-02`, `FIN-PLATFORMS`, `CTL-FIN-001`: mandatory tags are required; cost-center values are constrained to approved platform cost centers.
- `CLI-020`, `CLI-021`, `LOC-Azure`, `CTL-DAT-001`: classification tag values are checked and Azure location is fail-closed due to the unresolved residency contradiction.
- `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, `POL-SLA-01`: backup retention must match the selected service class and production rejects Bronze. The SLA data does not define a zone-redundancy mapping; a single VM cannot provide zone redundancy.
- `LZ-ORG-01`, `LZ-ORG-02`, `LZ-ORG-03`, `LZ-SEC-04`, `LZ-OPS-02`, `LZ-OPS-03`: per-environment subscriptions, policy guardrails, monthly/critical patch operations, and pipeline-only changes are landing-zone/process requirements, not resources created here.
- `CLI-022`, `CLI-023`, `FRAMEWORKS`: use Terraform, reviewed pipeline changes, and the client state standard. Compliance framework implementation and evidence are caller responsibilities.
- Approval workflow rules `APR-01` through `APR-06` are documented workflow requirements and are not infrastructure controls.

The module follows baseline pattern `PAT-014` for the private, segmented VM component and its least-privilege network expectations; it does not create the full three-tier application, load balancers, or database. Client-specific VM rules `PAT-VM-001-R01` through `PAT-VM-001-R07` inform the hardened image, network, encryption, patching, identity, and backup requirements. Azure handles authenticated IMDS requests using its platform-specific metadata protocol; AWS-specific IMDSv2 settings are not applicable.

## Provider guidance

Follows Azure Well-Architected and Azure Security Benchmark guidance by using private networking, managed identity, customer-managed disk encryption, secure boot/vTPM, platform-managed patching, monitoring integration, and explicit deletion protection. The caller must confirm the relevant CIS Azure benchmark and policy assignments, quota, image SKU compatibility, backup-vault immutability, Sentinel routing, and recovery objectives before production use.

## Existing modules and operational boundaries

No existing modules were supplied. Network, key, image, resource-group, vault, monitoring, identity, and subscription infrastructure are intentionally external inputs or caller prerequisites, rather than duplicated here. Do not put credentials or private keys in Terraform files or state; use federated identity and approved secret-management services.
