# Azure SQL database module

Creates an Azure SQL logical server and database in an existing resource group, with a private endpoint, private DNS zone group, Entra-only administrator authentication, customer-managed transparent data encryption, TLS 1.2+, SQL diagnostic settings, and service-class-based point-in-time backup retention. Public network access is disabled. Production databases receive a CanNotDelete management lock.

## Important: resolve residency conflict before use

The organisation data-residency setting says `yes` and its configured region list is `US`. The client’s Azure approved locations are `westeurope` and `northeurope`, while client personal-data rules require EU locations or approved data centers. These constraints have an empty intersection. The `location` validation intentionally fails for every value until the organisation’s region/residency configuration is corrected through the approved governance process. Do not weaken this validation to deploy. After reconciliation, update the permitted location values to the approved intersection and retain the documented EU mapping.

## Usage

```hcl
module "sql_database" {
  source = "<approved-private-module-registry-source>"

  resource_group_name          = var.resource_group_name
  location                     = var.location
  business_platform            = "fin"
  environment                  = "prod"
  component                    = "ledger"
  service_class                = "Gold"
  sku_name                     = "GP_Gen5_2"
  tenant_id                    = var.tenant_id
  entra_admin_login_username   = var.entra_admin_login_username
  entra_admin_object_id        = var.entra_admin_object_id
  customer_managed_key_id      = var.customer_managed_key_id
  private_endpoint_subnet_id   = var.private_endpoint_subnet_id
  private_dns_zone_id          = var.private_dns_zone_id
  log_analytics_workspace_id   = var.log_analytics_workspace_id

  tags = {
    Owner              = "database-platform"
    CostCentre         = "CC-1100"
    Environment        = "Production"
    Application        = "ledger"
    BusinessUnit       = "Finance"
    DataClassification = "PII"
    cost-center        = "CC-1100"
    owner              = "database-platform"
    environment        = "Production"
    business-platform  = "fin"
    data-classification = "PII"
    service-class      = "Gold"
  }
}
```

Pass identity values and resource IDs from trusted caller configuration or approved modules; do not place credentials or secrets in Terraform source. The example values are illustrative. The caller must configure the AzureRM provider, its subscription context, and remote state. For production, use the organisation's encrypted, locked, versioned Azure Storage state backend and approved CI/CD OIDC federation.

## Inputs

| Name | Description |
| --- | --- |
| `resource_group_name` | Existing resource group. |
| `location` | Azure region; currently blocked by the incompatible residency inputs described above. |
| `business_platform` | Approved platform short code: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | `dev`, `test`, `staging`, `prod`, or `dr`; production requires Silver or Gold. |
| `component` | Lowercase database component used in the generated name. |
| `service_class` | Bronze, Silver, or Gold; controls retention and Gold zone redundancy. |
| `sku_name` | Azure SQL Database SKU. Confirm Gold SKU zone-redundancy support. |
| `tenant_id`, `entra_admin_login_username`, `entra_admin_object_id` | Microsoft Entra tenant and administrator identity configuration. No SQL administrator password is used. |
| `customer_managed_key_id` | Existing Key Vault key resource ID. |
| `private_endpoint_subnet_id` | Existing subnet in the approved hub-and-spoke network. |
| `private_dns_zone_id` | Existing `privatelink.database.windows.net` private DNS zone ID. |
| `log_analytics_workspace_id` | Central workspace receiving SQL diagnostics for Sentinel integration. |
| `tags` | Tag map, including required organisation and client keys; cost center values are validated. |

## Outputs

`sql_server_id`, `sql_server_name`, `database_id`, `database_name`, `private_endpoint_id`, and `server_identity_principal_id`.

## Rules and patterns

- Applied client requirements include approved Azure location and personal-data residency controls; customer-managed encryption; private data-tier access; Entra identity and no shared SQL authentication; TLS 1.2+; central audit logging to the Sentinel-connected workspace; platform cost-center and mandatory tags; service-class retention; production service-class restrictions and deletion protection; hub-and-spoke private endpoint placement; and Terraform/pipeline, state, support, and governance expectations. See the module generation record for the exact rule IDs and enforcement details.
- Backup retention is configured as Bronze 7 days, Silver 30 days, and Gold 90 days. This database resource does not create an Azure Backup vault, immutable cross-subscription copy, restore-test schedule, or backup policy; those are landing-zone/platform responsibilities.
- The server uses a system-assigned identity for key integration. Grant it the required Key Vault key permissions externally. The supplied key must satisfy the client's yearly rotation and Key Vault purge-protection standards.
- Central diagnostic settings are created for SQL security audit events and supported database operational categories. Workspace retention, immutable audit archive, Sentinel connectors/analytics, Defender for Cloud, Rapid7, ServiceNow CMDB registration, and alerting are platform integrations and must be confirmed outside this module.
- Client pattern `PAT-DATA-002` requirements are reflected in private endpoint access, encryption, retention, Entra authentication, production deletion lock, and audit diagnostics. Portal baseline patterns followed: `PAT-020` (managed relational database with HA) and `PAT-026` (multi-zone high availability). Gold enables zone redundancy; validate regional and SKU support before deployment.
- The Azure landing zone must provide the per-platform/per-environment subscription, separate environment management groups, hub VNet/Azure Firewall, forced egress, ExpressRoute with VPN backup, approved private DNS, policy guardrails, and workload identity federation. This module does not create those shared services.
- Existing approved network, Key Vault, backup, monitoring, and landing-zone modules should provide referenced subnet, DNS zone, key, workspace, and vault resources; no such existing module was supplied for this request.

## Operations and approvals

Deploy through the approved version-controlled Terraform pipeline with OIDC federation; use separate production and non-production subscriptions and per-environment state. Arrange ServiceNow CI registration, monitoring ownership, restore tests, and daily drift checks. Client approval workflow applies as documented: Platform Owner for monthly cost above €500; Finance Officer for cost above €5,000 or platform budget; Security Officer for internet/partner-facing requests; Product Owner for qualifying production changes; and CCoE for pattern deviations or new patterns. The SQL endpoint in this module is private only.
