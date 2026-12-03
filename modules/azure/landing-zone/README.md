# Azure landing-zone governance module

Creates one Azure management group per configured environment beneath an existing parent management group, associates supplied subscription IDs, and assigns required policy definitions at each environment scope. Names follow `nwd-<platform>-<env>`. The module does not create subscriptions, identity configuration, networks, a Log Analytics workspace, Sentinel, or Azure Policy definitions.

## Usage

```hcl
module "landing_zone" {
  source = "./modules/landing_zone"

  parent_management_group_id = var.parent_management_group_id
  platform                  = "fin"
  location                  = "westeurope"
  subscription_ids_by_environment = {
    Production = [var.production_subscription_id]
    Development = [var.nonproduction_subscription_id]
    Test        = [var.nonproduction_subscription_id]
  }

  # Supply approved policy definition IDs and parameters from your governance estate.
  policy_assignments = var.landing_zone_policy_assignments

  tags = var.landing_zone_tags
}
```

The caller must configure the AzureRM provider and authenticate using workload identity federation/OIDC or another approved short-lived identity. Do not use static credentials. Keep Terraform state in the organisation's encrypted, locked, versioned Azure Storage backend, separated by environment; deploy through the approved pipeline.

## Inputs

| Name | Description | Required |
| --- | --- | --- |
| `parent_management_group_id` | Existing parent management group ID. | Yes |
| `policy_assignments` | Map containing the five required policy keys (`allowed_locations`, `deny_public_storage`, `required_tags`, `diagnostics`, `deny_local_auth`), each with a policy `definition_id` and optional JSON-encoded `parameters`. | Yes |
| `tags` | Tag values including all organisation and client-required keys. Management groups and policy assignments are not taggable; provide values for policy configuration and downstream taggable resources. | No, but required tag keys must be present |
| `platform` | Platform component of the management group name. Defaults to `platform`. | No |
| `environments` | Environment names for which to create groups. Defaults to the organisation's five environments. | No |
| `subscription_ids_by_environment` | Existing subscription IDs to associate with each matching environment group. Subscription creation is outside this module. | No |
| `location` | Location for policy assignments; restricted to `westeurope` or `northeurope`. | No |

## Outputs

- `management_group_ids`: environment-to-management-group-ID map.
- `management_group_names`: environment-to-management-group-name map.
- `policy_assignment_ids`: IDs of policy assignments by environment and policy key.

## Rules and patterns applied

- `LZ-ORG-01`, `LZ-ORG-02`, `LZ-ORG-03`: create environment management-group boundaries and accept existing subscriptions per environment; subscriptions are not created here.
- `LZ-ORG-04`: construct group names using the `nwd-<platform>-<env>` convention.
- `LZ-FIN-02`, `CLI-018`, `FIN-PLATFORMS`: require the specified organisation and client tag keys and validate cost centers and service class. The required policy definitions must enforce tags on downstream resources.
- `LOC-Azure`, `CLI-004`: validate the policy-assignment location against approved Azure locations.
- `LZ-SEC-04`, `PAT-037`: assign supplied location, public-storage, tag, diagnostics, and local-authentication policy definitions at each environment management group. Correct policy semantics and parameter values must be verified by the caller.
- `LZ-LOG-01`, `LZ-LOG-02`, `LZ-LOG-03`: the diagnostics assignment is a required integration point; connect it to the separately managed central Log Analytics and Sentinel estate and configure its retention there.
- `PAT-001`, `PAT-003`, `PAT-045`: implement the environment-segmented governed management-group foundation and policy-assignment boundary. Other landing-zone capabilities are integrations, not resources created by this module.
- `APR-01` through `APR-06`: approval workflows are process requirements, not infrastructure; obtain the required approvals through the organisation's change workflow.

## Region and residency note

The module validates Azure locations against `westeurope` and `northeurope`, consistent with `LOC-Azure` and `CLI-004`. The organisation's `regions` value is `US`, while the client rules require EU locations for personal data (`CLI-021`, `CTL-DAT-001`) and the approved Azure locations are in Europe. These requirements conflict. Resolve the residency scope with the data owner before production use; this module does not claim that a US residency requirement is met by either approved Azure location.

## Integrations and operational prerequisites

Use the existing Azure landing-zone estate for Entra ID federation and PIM/CyberArk privileged access, workload identity federation for the deployment pipeline, a hub VNet with Azure Firewall and ExpressRoute/VPN, central audit-log ingestion and Sentinel, Defender for Cloud, Rapid7, immutable Azure Backup vaults, ServiceNow CMDB registration, and budgets. This module assigns policy definitions supplied by the caller; confirm they implement the required controls and connect diagnostics to the approved central destination. Configure subscription placement and separation in the management-group hierarchy according to the approved per-platform/per-environment model. Follow the applicable CIS Azure benchmark, ISO 27001, GDPR, and HIPAA control requirements through the wider landing-zone design.

No taggable resource is created by this module. For downstream taggable resources, merge the supplied tag values with mandatory tags and enforce them using the required tag policy. Customer-managed encryption keys, TLS settings, logging retention, and deletion protections for workload resources must be configured by the modules that create those resources.
