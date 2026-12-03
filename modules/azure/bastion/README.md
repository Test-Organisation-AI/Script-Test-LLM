# Azure Bastion module

Deploys one Azure Bastion host using the approved `nwd-<platform>-<env>-<component>` naming convention. It uses the existing `AzureBastionSubnet`, defaults to private-only connectivity, forwards Bastion audit logs to a central Log Analytics workspace, and creates a `CanNotDelete` management lock for Silver and Gold. No provider configuration or credentials are included; configure Azure authentication and the `azurerm` provider in the calling root module.

## Requirements and scope

- Terraform `>= 1.6` and `hashicorp/azurerm` `~> 4.0`.
- The caller provides an existing resource group, an appropriately sized and routed `AzureBastionSubnet`, and a Log Analytics workspace connected to Microsoft Sentinel.
- The subnet must be in the hub-and-spoke design and have the Azure-required address space (at least `/26`). This module accepts its ID and checks the supplied subnet name, but does not inspect or create the VNet, subnet, firewall, route tables, DNS, or ExpressRoute/VPN connectivity.
- Private-only mode is enabled by default and requires Azure Bastion Standard support for private-only connectivity in the target configuration. If public connectivity is explicitly needed, supply an existing Standard static public IP and set `private_only = false`; this requires client security approval and is not the default.
- Configure the caller's subscription and deployment identity through Entra ID workload identity federation/OIDC and the approved pipeline. Do not use static credentials. Entra PIM/CyberArk access controls are managed outside this module.

## Inputs

| Name | Required | Description |
|---|---:|---|
| `platform` | Yes | Approved business platform ID: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. It is used in the resource name and must agree with the cost-center tag. |
| `environment` | Yes | `Development`, `Staging / UAT`, `Production`, `Test`, or `Disaster recovery`. Production requires Silver or Gold. |
| `service_class` | Yes | `Bronze`, `Silver`, or `Gold`; controls zone count, production eligibility, and deletion lock. |
| `resource_group_name` | Yes | Existing resource group in the correct subscription. |
| `location` | Yes | `westeurope` or `northeurope` only. |
| `subnet_id` | Yes | ID of the existing Bastion subnet. |
| `log_analytics_workspace_id` | Yes | Central workspace ID; use the workspace integrated with Microsoft Sentinel. |
| `tags` | Yes | Map with non-empty `Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, and `DataClassification`. CostCentre must match the selected platform. |
| `private_only` | No | Defaults to `true`. Set false only with approval and an existing public IP. |
| `public_ip_address_id` | No | Existing Standard static public IP ID when private-only is false. |
| `availability_zones` | No | Defaults to `["1", "2", "3"]`; uses 1/2/3 zones for Bronze/Silver/Gold respectively. Verify availability for the selected location. |
| `scale_units` | No | Defaults to 2; whole number from 2 to 50. |
| `client_identifier` | No | Fixed to `nwd` by the client standard. |
| `component` | No | Defaults to `bastion`; used in the generated name. |
| `subnet_name` | No | Defaults to and must equal `AzureBastionSubnet`. |

The generated name is `nwd-<platform>-<normalized-environment>-<component>`. The module writes both the organisation's required tag keys and standardized aliases (`cost-center`, `owner`, `environment`, `business-platform`, `data-classification`, and `service-class`).

## Outputs

- `bastion_id`, `bastion_name`: Bastion identity and generated name.
- `diagnostic_setting_id`: Diagnostic setting forwarding `BastionAuditLogs` to the supplied workspace.
- `deletion_lock_id`: Lock ID for Silver/Gold; null for Bronze.
- `service_class_backup_retention_days`: Policy reference value (7/30/90 days). Bastion is a stateless managed service; this module does not create a backup policy or back up Bastion configuration.

## Client rules and implementation notes

- `CLI-001`, `LZ-ORG-04`: fix the client identifier to `nwd` and compose the client naming format in locals.
- `CLI-002`, `CLI-022`, `CLI-023`: this is a Terraform module for Azure; state is not configured here. The caller must use the encrypted, locked, versioned per-environment Azure Storage backend.
- `CLI-007`, `CLI-008`, `LZ-IAM-01`, `LZ-IAM-03`, `LZ-IAM-05`, `CTL-ID-001`: deployment identity and privileged workforce access remain caller/landing-zone responsibilities; use Entra ID federation, MFA, PIM, and CyberArk without static credentials.
- `CLI-009`, `LZ-NET-01`, `LZ-NET-04`, `LZ-NET-05`, `CTL-NET-001`: private-only Bastion is the default. The module consumes an existing hub/spoke Bastion subnet; network routing and firewall controls remain in the landing zone. Public WAF ingress is not the Bastion administration path.
- `CLI-010`, `LZ-NET-03`: hybrid connectivity is expected from the existing network foundation; this module does not create ExpressRoute or VPN resources.
- `LOC-Azure`, `CLI-004`, `CLI-021`, `CTL-DAT-001`: location validation permits only `westeurope` and `northeurope`. This maps the organisation's EU residency requirement to the approved Azure locations; the broader organisation region labels `EU` and `US` do not expand this module's allowed locations.
- `CLI-012`, `LZ-KEY-01`, `LZ-KEY-02`, `CTL-ENC-001`: Bastion is an Azure-managed service and this resource does not expose a customer-managed encryption-key setting. Confirm the Azure service's encryption and TLS guarantees against client requirements; see warnings before production use.
- `CLI-014`, `LZ-LOG-01`, `LZ-LOG-02`, `LZ-LOG-03`, `CTL-LOG-001`: Bastion audit logs are sent to the required workspace, which must be connected to Sentinel. Workspace retention (90 days hot plus one-year archive), immutable archive configuration, alerting, and log review are administered centrally, not by this module.
- `CLI-016`, `CLI-024`, `CTL-OPS-001`, `LZ-OPS-01`: register the deployment and CI in ServiceNow and assign Cloud Platform Operations support ownership through the approved operational workflow.
- `CLI-018`, `LZ-FIN-02`, `CTL-FIN-001`, `FIN-PLATFORMS`: require the organisation's mandatory tag map, generate the client's canonical tag aliases, validate allowed cost centers, and validate that CostCentre corresponds to the selected platform. Budget alerts are external.
- `CLI-020`: require the mandatory `DataClassification` tag. The module does not store application or cardholder data.
- `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, `POL-SLA-01`, `LZ-BCK-03`, `CTL-BCK-001`: validate the class and disallow Bronze in production; map classes to 7/30/90-day retention and 1/2/3 zones, and add a deletion lock for Silver/Gold. Bastion itself is stateless and is not backed up by this module; the retention value is a platform policy reference, not a Bastion backup configuration.
- `LZ-ORG-01`, `LZ-ORG-02`, `LZ-ORG-03`, `CTL-ENV-001`: subscription separation per platform/environment is an existing landing-zone requirement; select the correct subscription and environment before calling the module.
- `LZ-SEC-01`, `LZ-SEC-02`, `LZ-SEC-03`, `LZ-SEC-04`, `LZ-OPS-03`, `FRAMEWORKS`: native Defender for Cloud, Azure Policy/CIS posture, Rapid7, regional guardrails, and pipeline-only change/drift controls are landing-zone controls and must be verified in the target subscription. This module is not a compliance certification.
- `APR-01` through `APR-06`: follow the client's approval workflow for cost thresholds, internet-facing changes, production changes, deviations, and new patterns; approvals are workflow requirements and are not infrastructure resources.

## Patterns and provider guidance

Uses the portal baseline patterns `PAT-001` Cloud Landing Zone, `PAT-002` Hub-and-Spoke Network, `PAT-003` Multi-Account / Subscription Segmentation, `PAT-004` Identity Federation and SSO, `PAT-005` Hybrid Connectivity, `PAT-032` Zero Trust Access, `PAT-037` Policy-as-Code Guardrails, and `PAT-045` Compliance-Ready Cloud Landing Zone. These are integration assumptions and guardrails, not resources created by this module.

Follows Microsoft Azure guidance by using the existing governed landing zone, existing network resources, explicit location and naming controls, resource tags, centralized monitoring, a minimum Standard SKU, and private-only connectivity by default. Scale units and zone count should be sized and cost-reviewed for the service class.

## Example

```hcl
module "bastion" {
  source = "./modules/azure-bastion"

  platform                   = "fin"
  environment                = "Production"
  service_class              = "Gold"
  resource_group_name        = "rg-fin-prod-network"
  location                   = "westeurope"
  subnet_id                  = azurerm_subnet.bastion.id
  log_analytics_workspace_id = var.sentinel_workspace_id
  private_only               = true

  tags = {
    Owner             = "Platform Operations"
    CostCentre        = "CC-1100"
    Environment       = "Production"
    Application       = "Admin Access"
    BusinessUnit      = "Finance"
    DataClassification = "Internal"
  }
}
```

The example assumes the caller has already provisioned the resource group, subscription placement, hub network, Bastion subnet, workspace, and pipeline identity. No credentials or provider block belong in this module.