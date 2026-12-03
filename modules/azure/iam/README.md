# Azure IAM role definition module

Creates one Azure custom RBAC role definition at a caller-selected management group, subscription, or resource-group scope. It does not create role assignments, identity objects, Entra ID configuration, or credentials. Permissions are explicit inputs for security review; the module rejects the unrestricted `*` control-plane action and prevents the Developer role class from being used in the production environment.

## Security and operating boundary

Use Entra ID federation and the client’s approved role model for workforce access. Grant privileged access through Entra PIM and CyberArk with just-in-time approval; create role assignments through a separately reviewed deployment or existing access-management process. Do not put credentials, secrets, or personal data in Terraform configuration or the role description. Configure the caller’s Terraform pipeline to use workload identity federation rather than static credentials.

The module accepts and validates `tags` because the client requires a consistent module input contract. Azure custom role definitions have no tag field in the Azure resource API, so these values are not attached to the role. Apply the mandatory tags to taggable surrounding resources and maintain ownership/cost attribution for role definitions through the client’s governance and inventory processes.

This is an IAM resource and has no Azure region parameter; Azure RBAC role definitions are scoped, not deployed to a region. For regional resources used alongside this module, the client’s approved Azure locations are `westeurope` and `northeurope`. The module does not configure encryption, network exposure, resource logs, Sentinel forwarding, budgets, or backups; those controls are owned by the relevant Azure platform services and landing zone.

## Inputs

| Name | Description | Required |
|---|---|---:|
| `scope_id` | Absolute Azure scope ID for the role definition. Use the subscription for the target platform and environment. | Yes |
| `platform` | Lowercase platform ID used in the name, such as `fin` or `eng`. | Yes |
| `environment` | `development`, `staging`, `production`, `test`, or `disaster-recovery`. | Yes |
| `component` | Lowercase role-specific name suffix, such as `reader` or `operator`. | Yes |
| `role_class` | `Reader`, `Developer`, `Operator`, or `Platform administrator`. Developer is prohibited in production. | Yes |
| `description` | Non-empty role purpose and ownership context. | Yes |
| `actions` | Non-empty, explicit Azure control-plane actions; unrestricted `*` is prohibited. | Yes |
| `not_actions` | Excluded control-plane actions. | No; defaults to `[]` |
| `data_actions` | Explicit data-plane actions. | No; defaults to `[]` |
| `not_data_actions` | Excluded data-plane actions. | No; defaults to `[]` |
| `assignable_scopes` | Absolute scopes at which the role may be assigned; must include `scope_id`. Defaults to `[scope_id]`. | No |
| `tags` | Client-required tag map, validated for required keys and approved cost centers. Not applied because Azure role definitions are not taggable. | Yes |

## Outputs

| Name | Description |
|---|---|
| `role_definition_id` | Azure resource ID of the custom role. |
| `role_name` | Generated role name. |
| `scope_id` | Scope where the role definition is created. |
| `assignable_scopes` | Role assignment scopes. |

## Client rules and patterns applied

- `CLI-001`, `LZ-ORG-04`: generated name follows `nwd-<platform>-<env>[-<component>]`; `nwd` is the client identifier.
- `CLI-002`: the module targets Azure only.
- `CLI-007`, `LZ-IAM-01`: workforce identity is expected to use Entra ID SSO and MFA; identity configuration is outside this role-definition resource.
- `CLI-008`, `LZ-IAM-03`: no assignment is created; privileged grants belong in CyberArk/Entra PIM JIT workflows.
- `LZ-IAM-02`: the role class is constrained to Reader, Developer, Operator, or Platform administrator. The caller must ensure the supplied action set matches the approved access design.
- `LZ-IAM-04`: emergency-access accounts are not created or modified by this module; manage and alert on them through the client’s CyberArk process.
- `LZ-IAM-05`, `CTL-ID-001`: this module contains no static credentials. Configure the caller’s pipeline with Azure workload identity federation and production approval controls.
- `LZ-IAM-06`: this module creates no local users or long-lived keys.
- `CLI-018`, `LZ-FIN-02`, `FIN-PLATFORMS`: the `tags` input requires the organisation and client-mandated keys and validates `CostCentre`/`cost-center` against the approved client cost-center values. Azure does not accept tags on this resource type.
- `LZ-ORG-01`, `LZ-ORG-02`, `LZ-ORG-03`: scope selection is a caller responsibility; use the client’s separate subscription per business platform and environment and its shared test/development subscription model.
- `CLI-022`, `CLI-023`, `LZ-OPS-03`: use Terraform in the client pipeline and a separately configured encrypted, locked, versioned per-environment backend; run changes through the pipeline and perform drift checks there.
- `CTL-OPS-001`, `LZ-OPS-01`: register the deployment and ownership in ServiceNow/CMDB through the client’s deployment workflow.
- Baseline patterns followed: `PAT-004` (identity federation and SSO) and `PAT-032` (zero-trust, least-privilege access). These are implemented as access-design boundaries and operational requirements; this module does not configure Entra ID or PIM.

## Provider recommendations

The module uses the AzureRM provider, scopes the role definition explicitly, keeps permissions caller-specified and avoids an unrestricted `*` control-plane grant. It does not create assignments, following least-privilege and separation-of-duties practices. Follow the Azure Well-Architected Framework and Azure Security Benchmark through the landing zone and review the effective permission set before deployment.

## Example

```hcl
module "iam_role" {
  source = "<approved-private-module-registry-source>"

  scope_id   = "/subscriptions/<subscription-guid>"
  platform   = "fin"
  environment = "development"
  component  = "reader"
  role_class = "Reader"
  description = "Read-only role for the Finance development platform, subject to access review."

  actions = [
    "*/read",
  ]

  tags = {
    Owner             = "platform-team"
    CostCentre        = "CC-1100"
    Environment       = "Development"
    Application       = "finance-platform"
    BusinessUnit      = "Finance"
    DataClassification = "Internal"
    cost-center       = "CC-1100"
    owner             = "platform-team"
    environment       = "Development"
    business-platform = "fin"
    data-classification = "Internal"
    service-class     = "Silver"
  }
}
```

The example permission is illustrative only and must be reviewed against the target scope and Azure RBAC action semantics before use. Replace the placeholder subscription scope and private registry source with caller-provided values; do not hard-code subscription identifiers in reusable module code.
