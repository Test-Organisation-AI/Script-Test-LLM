# Azure private load balancer module

Creates a Standard Azure Load Balancer with a private frontend, one backend address pool, a health probe, and a load-balancing rule. It is designed for an existing private workload spoke and does not create a public IP, WAF, VNet, subnet, resource group, subscription, or landing zone.

## Naming and location

The name follows `nwd-<platform>-<env>[-<component>]`; the default component is `lb`. Use short environment tokens `dev`, `stg`, `prod`, `test`, or `dr`. The location input accepts only `westeurope` (Netherlands) and `northeurope` (Ireland), implementing `LOC-Azure` and the organisation's EU data-residency constraint. Azure location names are the provider-specific mapping for the organisation's approved EU region; the organisation's general `EU`/`US` region labels do not expand the specifically approved Azure location list.

## Security, reliability, and operations

- The frontend is private and uses an existing subnet ID. Public-facing workloads must use the enterprise WAF/Application Gateway in the hub; this module does not create or bypass that WAF.
- Standard SKU and a zonal frontend are used. Silver and Gold require at least two zones; the default selects zones 1, 2, and 3. Confirm the selected zones are available and suitable in the target subscription and location.
- Diagnostic settings send load-balancer alert events, probe health status, and all metrics to the supplied central Log Analytics workspace. The landing zone is responsible for workspace retention, archival, and Microsoft Sentinel connectivity.
- The load balancer does not store application data or expose a TLS termination setting. Configure TLS 1.2 or higher on the application/backend or the enterprise WAF, as appropriate. Confidential, PII, and PCI application data encryption and customer-managed keys must be implemented by the applicable workload services; they are not load-balancer features.
- Backup and deletion protection do not apply to this network resource. Service-class backup retention and restore testing remain the responsibility of stateful workload resources and the approved Azure Backup policies.
- Resource tags are required, including the six organisation-mandated keys and the client chargeback keys. The `cost-center` value is checked against the approved FIN-PLATFORMS cost centers.

## Inputs

| Name | Description |
| --- | --- |
| `platform` | Platform short code used in the resource name, such as `fin` or `eng`. |
| `environment` | Naming token: `dev`, `stg`, `prod`, `test`, or `dr`. |
| `component` | Optional naming component; defaults to `lb`. |
| `location` | Approved Azure location: `westeurope` or `northeurope`. |
| `resource_group_name` | Existing workload resource group name. |
| `subnet_id` | Existing private spoke subnet resource ID. |
| `log_analytics_workspace_id` | Central Log Analytics workspace resource ID. |
| `service_class` | `Bronze`, `Silver`, or `Gold`; production allows only Silver or Gold. |
| `zones` | Availability-zone numbers; defaults to all three zones. Silver and Gold require at least two. |
| `protocol` | Load-balancing protocol: `Tcp`, `Udp`, or `All`; defaults to `Tcp`. |
| `frontend_port` | Private frontend port; defaults to 443. |
| `backend_port` | Backend port; defaults to 443. |
| `probe_protocol` | `Tcp` or `Https`; defaults to `Tcp`. |
| `probe_port` | Probe port; defaults to 443. |
| `probe_path` | HTTPS probe path; defaults to `/`. |
| `idle_timeout_in_minutes` | Rule idle timeout; defaults to 15 minutes. |
| `tags` | Tag map containing all mandatory organisation and client financial tags. |

## Outputs

- `load_balancer_id`: Resource ID.
- `load_balancer_name`: Generated resource name.
- `frontend_private_ip_configuration`: Frontend configuration name. The dynamically assigned address is available from the Azure resource after deployment.
- `backend_address_pool_id`: Pool ID for attaching workload backend addresses.

## Usage

```hcl
module "private_load_balancer" {
  source = "<approved-private-module-registry-path>"

  platform                    = "fin"
  environment                 = "prod"
  component                   = "web-lb"
  location                    = "westeurope"
  resource_group_name         = "<existing-workload-resource-group>"
  subnet_id                   = "<existing-private-subnet-resource-id>"
  log_analytics_workspace_id  = "<central-log-analytics-workspace-resource-id>"
  service_class               = "Silver"
  zones                       = ["1", "2", "3"]

  tags = {
    Owner              = "<owner-team>"
    CostCentre         = "CC-1100"
    Environment        = "Production"
    Application        = "<application-name>"
    BusinessUnit       = "<business-unit>"
    DataClassification = "Confidential"
    cost-center        = "CC-1100"
    owner              = "<owner-team>"
    environment        = "Production"
    business-platform  = "fin"
    data-classification = "Confidential"
    service-class      = "Silver"
  }
}
```

The caller configures the AzureRM provider and authenticates through the organisation's approved OIDC workload identity federation. Do not put credentials in module inputs or Terraform code. Use the approved Terraform pipeline and private module registry, with per-environment encrypted, locked, versioned state. Deploy into the platform/environment subscription and management-group structure; use the existing hub-and-spoke network, central firewall, and approved private subnet. Attach backend resources to `backend_address_pool_id` and implement application health checks and TLS settings in the workload.

## Rules and patterns applied

Client controls enforced in this module include `LOC-Azure` for location, `CLI-001` and `LZ-ORG-04` for naming identity, `CLI-009`, `CTL-NET-001`, and `LZ-NET-05` for private load balancing and WAF boundary, `CLI-018`, `LZ-FIN-02`, and `FIN-PLATFORMS` for tags and chargeback, `CLI-020` for classification tags, `CLI-021` and `CTL-DAT-001` for location, `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, and `POL-SLA-01` for service-class/zone validation, and `CTL-LOG-001`, `CLI-014`, `LZ-LOG-01`, `LZ-LOG-02`, and `LZ-LOG-03` through central diagnostic delivery. `LZ-NET-01`, `LZ-NET-03`, `LZ-NET-04`, and `LZ-NET-06` are addressed by requiring an existing private spoke subnet and documenting the existing hub, connectivity, egress, and environment-segmentation requirements.

The module follows baseline patterns `PAT-002` (Hub-and-Spoke Network) and `PAT-026` (Multi-AZ High Availability). Existing landing-zone components must provide management-group/subscription separation, Entra ID and PIM, hybrid connectivity, central firewall and WAF, Azure Policy/Defender, Rapid7, Sentinel, Azure Backup, ServiceNow registration, and pipeline-only deployment. Approval workflow requirements remain in the client deployment process and are not implemented as Azure resources by this module.

## Existing modules and platform responsibilities

No existing client module was provided. Reuse the organisation's separately managed landing-zone/network, WAF, identity, monitoring, key-management, backup, and policy modules where available; pass their subnet and workspace IDs here rather than recreating those resources. Confirm ServiceNow CI registration, Rapid7 coverage, Sentinel ingestion/retention, and Azure Policy compliance through the platform pipeline before production use.
