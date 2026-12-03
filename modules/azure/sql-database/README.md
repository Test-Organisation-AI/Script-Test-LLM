# Azure SQL database module

Creates one Azure SQL database on an existing Azure SQL logical server. It applies the ACME Bank naming convention (`nwd-<platform>-<env>-<component>`), configures the server's transparent data encryption protector with the supplied customer-managed Key Vault key, sets class-based short-term backup retention, sends database diagnostics to Log Analytics, and adds a deletion lock in production.

The module does not create a SQL server, Key Vault, private endpoint, private DNS zone, Log Analytics workspace, Sentinel workspace, subscription, backup vault, or network infrastructure. The SQL server is shared infrastructure: configuring its encryption protector is a server-level change that can affect every database on that server. Coordinate ownership and key rotation with the server owner before applying.

## Prerequisites and external controls

- Supply an existing SQL server in the selected approved region. The server must have a managed identity with Key Vault permissions for the customer-managed key, and its Key Vault must have the required protection and access policies.
- The SQL server must enforce TLS 1.2 or higher, use Entra ID authentication, and be reachable only through the approved private endpoint and private DNS configuration. Those controls are server/network-level settings and are not created or independently verified by this database module. Do not deploy until they are confirmed.
- Supply a Log Analytics workspace connected to Microsoft Sentinel. Diagnostic settings here forward SQL security audit and operational categories to that workspace; workspace retention, Sentinel connector configuration, and alerting are managed outside this module.
- Choose an SKU that supports the requested workload. Gold enables zone redundancy, which is available only for supported SKUs and locations.
- Azure SQL automated point-in-time restore retention is configured to 7 days for Bronze, 30 days for Silver, or 90 days for Gold. These settings do not create an immutable Azure Backup vault or replace separate-subscription backup copies and restore-test procedures.
- Use separate subscriptions for business platform and environment according to the Azure landing-zone design. The module expects the approved hub-and-spoke network and private database access to be established externally.
- Configure Terraform state in the organisation's Azure Storage backend with encryption, locking, versioning, and separate state per environment. The module does not configure its caller's backend or pipeline identity.

## Inputs

| Name | Description |
| --- | --- |
| `server_id` | Resource ID of the existing Azure SQL logical server. |
| `customer_managed_key_id` | Key Vault key URI used for the server's TDE protector. |
| `log_analytics_workspace_id` | Resource ID for SQL diagnostics; the workspace should feed Microsoft Sentinel. |
| `business_platform` | Approved code: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | `dev`, `staging`, `prod`, `test`, or `dr`. Use `prod` to activate the production lock and service-class validation. |
| `component` | Lowercase component name used in the database name. |
| `location` | Approved Azure region: `westeurope` or `northeurope`; must match the existing server. |
| `service_class` | `Bronze`, `Silver`, or `Gold`; defaults to `Silver`. Production permits only Silver or Gold. |
| `sku_name` | Azure SQL database SKU. |
| `collation` | Database collation; defaults to `SQL_Latin1_General_CP1_CI_AS`. |
| `tags` | Tag map containing non-empty `Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, and `DataClassification` values. CostCentre and DataClassification are validated. Client-standard aliases and `service-class` are added by the module. |

## Outputs

- `database_id`: Azure resource ID.
- `database_name`: Computed database name.
- `database_zone_redundant`: Whether zone redundancy is enabled.
- `backup_retention_days`: Configured short-term restore retention.

## Rules and patterns applied

- `LOC-Azure` restricts the supplied region to `westeurope` and `northeurope`. These locations are the organisation's approved EU mapping for data residency.
- `CLI-001` and `LZ-ORG-04` use the fixed `nwd` client identifier and `nwd-<platform>-<env>-<component>` naming convention.
- `CLI-012` and `LZ-KEY-01` configure the SQL server TDE protector with the supplied customer-managed key; `LZ-KEY-02` enables automatic key rotation. Key permissions and the server identity are external prerequisites.
- `CLI-018` and `LZ-FIN-02` require organisation tags and add the client-standard tag aliases. `FIN-PLATFORMS` validates CostCentre against the approved platform cost-centre list.
- `CLI-020` validates the DataClassification tag against the organisation's approved classifications. Sensitive classifications require the supplied customer-managed key.
- `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, `LZ-BCK-03`, and `CTL-BCK-001` map service class to 7, 30, or 90 days of automated restore retention. Gold enables zone redundancy. `POL-SLA-01` is enforced by rejecting Bronze in production.
- `PAT-DATA-002-R03` implements automated point-in-time restore retention. `PAT-DATA-002-R05` is implemented with a production-only Azure CanNotDelete lock. `PAT-DATA-002-R06` enables Gold zone redundancy. `PAT-DATA-002-R07`, `CLI-014`, `LZ-LOG-02`, and `CTL-LOG-001` are supported by forwarding SQL diagnostics to the supplied Sentinel-connected workspace.
- `PAT-DATA-002-R01`, `PAT-DATA-002-R02`, and `PAT-DATA-002-R04` require server-level encryption, TLS, private access, and Entra authentication. The module handles the TDE protector but depends on the existing server and network configuration for TLS, private endpoint enforcement, and identity authentication; verify those prerequisites before deployment.
- `PAT-020` is followed for managed relational database, backup, and resilience configuration. `PAT-026` is applied for Gold through zone redundancy. `FRAMEWORKS`, `CTL-NET-001`, and `CTL-ENC-001` inform the encryption, private-access, and TLS prerequisites documented above.
- `CLI-007`, `CLI-008`, `LZ-IAM-01`, `LZ-IAM-03`, `LZ-IAM-05`, and `CTL-ID-001` require Entra ID, privileged access management, and workload identity federation for the caller and existing server; this module does not create identities or credentials.
- `CLI-016`, `LZ-OPS-01`, and `CTL-OPS-001` require ServiceNow CMDB registration and support ownership through the deployment process. `APR-01` through `APR-06` describe approval workflow requirements and must be handled in the organisation's change process; they are not infrastructure settings.
- `CLI-022` is met by delivering this Terraform module. `CLI-023` documents the required encrypted, locked, versioned per-environment state backend, which is configured by the caller.

## Usage

```hcl
module "sql_database" {
  source = "./modules/sql_database"

  server_id                 = azurerm_mssql_server.shared.id
  customer_managed_key_id   = var.sql_tde_key_id
  log_analytics_workspace_id = var.sentinel_connected_workspace_id

  business_platform = "fin"
  environment       = "prod"
  component         = "ledger"
  location          = "westeurope"
  service_class     = "Gold"
  sku_name          = "GP_Gen5_2"

  tags = {
    Owner             = "Payments"
    CostCentre        = "CC-1100"
    Environment       = "Production"
    Application       = "Ledger"
    BusinessUnit      = "Finance"
    DataClassification = "PCI (card data)"
  }
}
```

Configure the Azure provider in the calling root module. Do not place credentials or secrets in module inputs or source files; use workload identity federation or the approved secrets service.