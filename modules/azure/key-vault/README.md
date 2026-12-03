# Azure Key Vault module

Creates an Azure Key Vault, a customer-managed RSA key with a 365-day automatic rotation policy, and an Azure Monitor diagnostic setting that sends audit events and metrics to a central Log Analytics workspace. The vault enables Azure RBAC, 90-day soft delete, purge protection, and private-only access. It does not create a private endpoint, private DNS zone, identity role assignments, or a Sentinel workspace.

## Usage

```hcl
module "key_vault" {
  source = "./modules/key_vault"

  location                    = "westeurope"
  resource_group_name         = "existing-security-rg"
  tenant_id                   = var.tenant_id
  platform                    = "fin"
  environment                 = "Production"
  component                   = "kv-a12"
  key_name                    = "workload-key"
  service_class               = "Gold"
  log_analytics_workspace_id  = var.central_log_analytics_workspace_id

  tags = {
    Owner              = "Cloud Security"
    CostCentre         = "CC-1100"
    Environment        = "Production"
    Application        = "Payments"
    BusinessUnit       = "Finance"
    DataClassification = "PCI (card data)"
    owner              = "Cloud Security"
    cost-center        = "CC-1100"
    environment        = "production"
    business-platform  = "fin"
    data-classification = "PCI (card data)"
    service-class      = "Gold"
  }
}
```

Configure the AzureRM provider, credentials, and Terraform backend in the calling root module or pipeline. Use workload identity federation/OIDC rather than static pipeline credentials. State should be per environment, encrypted, locked, and versioned in the organisation's Azure Storage backend.

## Inputs

| Name | Description |
|---|---|
| `location` | Required. `westeurope` or `northeurope`. |
| `resource_group_name` | Required existing resource group. |
| `tenant_id` | Required Entra tenant ID, supplied by the caller. |
| `platform` | Required approved platform: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | Required environment label; one of the values shown in the variable validation. |
| `component` | Required short globally unique component. Combined name follows `nwd-<platform>-<env>-<component>` and must fit the Azure Key Vault name limit. |
| `key_name` | Key name; defaults to `workload-key`. |
| `sku_name` | `Standard` by default; `Premium` creates an HSM-backed RSA-HSM key. |
| `service_class` | Required `Bronze`, `Silver`, or `Gold`; Production is restricted to Silver or Gold. |
| `log_analytics_workspace_id` | Required central workspace resource ID. The workspace should be connected to Sentinel and configured for the client's retention and archive requirements. |
| `tags` | Required tag map including the organisation and client-required keys. Validates approved cost centers, classifications, and service class. |

## Outputs

`key_vault_id`, `key_vault_name`, `key_vault_uri`, `key_id`, and `key_versionless_id`. Use the versionless key ID only with Azure services that support automatic key-version rollover.

## Applied client rules

- `CLI-001`, `LZ-ORG-04`: resource name uses the fixed `nwd` client identifier and `nwd-<platform>-<env>[-<component>]` naming convention.
- `CLI-002`: module targets Azure only.
- `LOC-Azure`, `CLI-004`, `CTL-DAT-001`: location validation allows only `westeurope` and `northeurope`. The organisation's EU residency requirement maps to these two approved Azure locations; the broader organisation regions value `US` does not expand this client-approved list.
- `CLI-007`, `CLI-008`, `LZ-IAM-01`, `LZ-IAM-03`, `LZ-IAM-06`, `CTL-ID-001`: vault authorization uses Azure RBAC and no access policies or credentials are embedded. Entra ID, MFA, PIM/CyberArk privileged access, federated deployment identity, and Azure Policy enforcement are caller/landing-zone responsibilities.
- `CLI-012`, `LZ-KEY-01`, `CTL-ENC-001`: creates a customer-managed RSA key; Premium selects RSA-HSM. TLS is provided by the Azure service endpoint. Key access and encryption use still require appropriate caller-side RBAC and service configuration.
- `LZ-KEY-02`: key rotation policy is configured for a 365-day expiry cycle with advance notification.
- `CLI-014`, `LZ-LOG-01`, `LZ-LOG-02`, `CTL-LOG-001`: diagnostic settings send Key Vault audit events and metrics to the required central Log Analytics workspace. Sentinel connection, immutable archive, and retention settings are managed outside this module.
- `LZ-LOG-03`: README documents the client's 90-day hot / one-year archive target; enforce it on the workspace and archive destination.
- `CTL-NET-001`, `LZ-SEC-04`: public network access is disabled and the network ACL defaults to deny. The caller must provide private connectivity and applicable Azure Policy guardrails.
- `CLI-018`, `LZ-FIN-02`, `FIN-PLATFORMS`, `CTL-FIN-001`: required organisation/client tag keys are validated; cost-center values are restricted to the approved platform cost centers.
- `CLI-020`: classification tag values are validated against the supplied client classification scheme and Restricted.
- `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, `POL-SLA-01`: service class is required and validated; Production requires Silver or Gold. Key Vault itself does not configure backup retention or zone redundancy. Apply backup/restore arrangements separately according to the selected service class.
- `CLI-022`, `LZ-OPS-03`: this is a Terraform module intended for pipeline-managed changes. The caller owns repository, registry, approval, and drift-detection controls.
- `APR-01`, `APR-02`, `APR-03`, `APR-04`, `APR-05`, `APR-06`: document-only approval workflow. Apply the relevant Platform Owner, Finance Officer, Security Officer, Product Owner, or CCoE approval in the deployment process.

## Patterns applied

- `PAT-034` Secrets and Key Management: central vault, customer-managed key, rotation policy, RBAC, and audit diagnostics.
- `PAT-035` Private Endpoints for PaaS Services: public access is disabled; the private endpoint and private DNS must be provisioned by the caller.
- `PAT-037` Policy-as-Code Guardrails: approved location and required tagging are validated in Terraform; broader Azure Policy controls remain landing-zone responsibilities.
- `PAT-045` Compliance-Ready Cloud Landing Zone: uses the supplied compliance-focused requirements for private access, customer key management, and audit configuration. This module does not certify compliance.

## Provider recommendations

- Azure Security Benchmark / Well-Architected Security: enable RBAC, disable public network access, use a customer-managed key, enable purge protection, and send audit logs centrally.
- Reliability: soft delete, purge protection, and automatic key rotation reduce recovery and key-aging risks.
- Operations: diagnose audit events centrally and deploy through versioned Terraform with caller-managed access and drift controls.
- Microsoft Cloud Adoption Framework: use approved naming, tags, locations, and the existing governed subscription and network foundation.

## Production prerequisites and limitations

- Provision a private endpoint, private DNS integration, and routes through the existing Azure hub-and-spoke network before use. The deployment identity and consumers must be able to reach the vault privately; a public deployment runner will not be able to access it after public access is disabled.
- Supply an existing resource group, tenant ID, central Log Analytics workspace ID, and globally unique Key Vault component. Ensure the workspace is connected to Sentinel and configured for 90-day hot retention and one-year archive.
- Grant least-privilege Key Vault RBAC roles through the landing zone or caller configuration. The module deliberately does not grant key-use access to users or workloads.
- Validate that downstream Azure services support the selected key type and the versionless key ID. Premium HSM-backed key use can incur additional cost.
- Key Vault backup/restore, separate immutable backup copies, scheduled restore tests, CMDB registration, budget alerts, and service-class-specific recovery objectives are not created by this module. Implement them in the platform's separate operational and backup controls.
- Confidential, PII, and PCI data require appropriate customer-managed-key use by consuming services; creating a vault key alone does not configure encryption for those services.
