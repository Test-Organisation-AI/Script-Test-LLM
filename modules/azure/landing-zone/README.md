# Azure landing zone management-group baseline

This module creates one environment management group under a caller-provided parent, associates one existing subscription, assigns Azure Policy guardrails for approved locations and required tags, and sends subscription Activity Log categories to a central Log Analytics workspace. It follows the client's `nwd-<platform>-<env>` naming decision. Azure management groups are global and cannot be tagged; the supplied tags are validated and required-tag policies are applied to resources in scope.

## Scope and prerequisites

This is the governance layer of a landing zone, not a complete Azure estate deployment. The caller must configure the AzureRM provider and supply an existing parent management group, subscription, and central Log Analytics workspace. The caller's identity needs permission to create management groups, associate subscriptions, create policy definitions and assignments, and configure subscription diagnostic settings.

Provision or connect the rest of the estate separately: Entra ID federation and PIM/CyberArk, emergency access, hub VNet/Azure Firewall, ExpressRoute and VPN backup, private DNS, Sentinel, Defender for Cloud, Rapid7, immutable backup vaults, budgets, ServiceNow CMDB integration, and CI/CD OIDC federation. Azure Policy and the pipeline should be operated through Terraform with daily drift checks. Existing shared-network and key-management modules are not supplied in this request; use those modules for the hub, private connectivity, Key Vault, and customer-managed key lifecycle rather than duplicating them here.

## Inputs

| Name | Required | Description |
|---|---:|---|
| `client_id` | No | Client naming identifier; defaults to and is validated as `nwd`. |
| `platform` | Yes | Approved business platform code: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | Yes | One of Development, Staging / UAT, Production, Test, or Disaster recovery. |
| `parent_management_group_id` | Yes | Existing parent management-group resource ID. |
| `subscription_id` | Yes | UUID of the existing subscription for this platform and environment. |
| `region` | No | Defaults to `westeurope`; validated to `westeurope` or `northeurope`. The region variable represents the deployment's approved regional context; management groups themselves are global. |
| `log_analytics_workspace_id` | Yes | Central workspace receiving subscription Activity Logs. Sentinel integration and retention are configured by the logging platform. |
| `tags` | Yes | Map with non-empty values for all required keys: `Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, `DataClassification`, `cost-center`, `owner`, `environment`, `business-platform`, `data-classification`, and `service-class`. Cost centers, classifications, platform consistency, service class, and Production class are checked. |

The approved Azure location IDs are `westeurope` (Netherlands) and `northeurope` (Ireland), from `LOC-Azure` and `CLI-004`. Because `organisation.data_residency` is yes, the region variable and the management-group location policy are restricted to these IDs. Policy denies resources whose Azure `location` is outside the approved list.

## Outputs

| Name | Description |
|---|---|
| `management_group_id` | Created environment management-group resource ID. |
| `management_group_name` | Created management-group name. |
| `subscription_association_id` | Subscription-to-management-group association ID. |
| `activity_log_diagnostic_setting_id` | Subscription Activity Log diagnostic-setting ID. |
| `policy_assignment_ids` | IDs of location and mandatory-tag assignments. |

## Usage

```hcl
module "landing_zone" {
  source = "./modules/azure-landing-zone"

  platform                     = "fin"
  environment                  = "Production"
  parent_management_group_id   = "/providers/Microsoft.Management/managementGroups/your-existing-parent"
  subscription_id              = var.subscription_id
  region                       = "westeurope"
  log_analytics_workspace_id   = var.central_log_analytics_workspace_id

  tags = {
    Owner             = "platform-team"
    CostCentre        = "CC-1100"
    Environment       = "Production"
    Application       = "landing-zone"
    BusinessUnit      = "Finance"
    DataClassification = "Internal"
    cost-center       = "CC-1100"
    owner             = "platform-team"
    environment       = "Production"
    business-platform = "fin"
    data-classification = "Internal"
    service-class     = "Silver"
  }
}
```

The example uses placeholders for existing Azure resource IDs; provide them through the caller's normal configuration. Do not store credentials in this module. Use the caller's federated identity/OIDC arrangement and protect Terraform state in the organisation's encrypted, locked, versioned Azure Storage backend, with per-environment state.

## Rules and patterns applied

Client requirements enforced directly include `CLI-001` (fixed/validated `nwd` identifier), `LOC-Azure` and `CLI-004` (approved Azure locations), `CLI-018` and `LZ-FIN-02` (required tag keys), `FIN-PLATFORMS` (approved cost centers and platform consistency), and `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, and `POL-SLA-01` (service-class tag validation and Production class restriction). `LZ-ORG-01` through `LZ-ORG-04` are reflected by one environment management group, per-platform/environment subscription association, shared Test/Development environment naming, and the `nwd-<platform>-<env>` convention.

`LZ-LOG-01`, `LZ-LOG-02`, `LZ-LOG-03`, `CLI-014`, and `CTL-LOG-001` are addressed by sending subscription Activity Log categories to the supplied central workspace. Sentinel forwarding and the required 90-day hot / one-year archive retention must be configured on that shared logging service; this module does not configure workspace retention or Sentinel. `LZ-SEC-04`, `PAT-037`, `PAT-001`, and `PAT-003` are implemented through management-group location and required-tag policy guardrails and environment/platform hierarchy.

The rest of the client baseline is an estate prerequisite rather than a resource this module can create: `CLI-002`, `CLI-007`, `CLI-008`, `CLI-009`, `CLI-010`, `CLI-012`, `CLI-013`, `CLI-016`, `CLI-017`, `CLI-020`, `CLI-021`, `CLI-022`, `CLI-023`, `CLI-024`, `CLI-025`; `LZ-IAM-01` through `LZ-IAM-06`; `LZ-NET-01`, `LZ-NET-03` through `LZ-NET-06`; `LZ-SEC-01` through `LZ-SEC-03`; `LZ-KEY-01` and `LZ-KEY-02`; `LZ-BCK-01` through `LZ-BCK-04`; `LZ-FIN-01`; `LZ-OPS-01` through `LZ-OPS-03`; `CTL-ID-001`, `CTL-NET-001`, `CTL-ENC-001`, `CTL-BCK-001`, `CTL-FIN-001`, `CTL-ENV-001`, `CTL-DAT-001`, `CTL-OPS-001`, and `FRAMEWORKS`. They require integration with the separately operated identity, network, key, detection, backup, finance, CMDB, and compliance services. `APR-01` through `APR-06` are approval workflow requirements and must be enforced by the organisation's request/change process, not by Azure infrastructure resources.

The module follows the Azure Cloud Adoption Framework landing-zone and governance approach, Azure Well-Architected security and operational guidance, and Azure Security Benchmark principles: central audit routing, policy guardrails, least-privilege deployment, and Terraform-managed changes. Azure Policy assignments do not configure CMK, TLS settings, private endpoints, Defender, or backups; workload modules and the platform must enforce those controls. For Confidential, PII, PCI, or other restricted workloads, use customer-managed keys and TLS 1.2+ in workload services.
