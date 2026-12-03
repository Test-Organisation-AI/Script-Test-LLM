# Azure IAM role assignment

Creates a subscription- or resource-group-scoped Azure RBAC assignment for the built-in **Reader** role. It accepts an Entra ID group, service principal, or managed identity object ID; direct user assignments and broader tenant or management-group scopes are not allowed. The caller configures the `azurerm` provider and authenticates through the organisation's approved OIDC/workload identity federation flow; do not put credentials in this module.

## Usage

```hcl
module "reader_assignment" {
  source = "./modules/azure-iam-reader"

  client_id      = "nwd"
  platform       = "fin"
  environment    = "production"
  component      = "reporting"
  region         = "westeurope"
  service_class  = "Silver"
  cost_center    = "CC-1100"
  scope          = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/finance-reporting"
  principal_id   = "11111111-1111-1111-1111-111111111111"
  principal_type = "Group"

  tags = {
    Owner             = "Finance Platform"
    CostCentre        = "CC-1100"
    Environment       = "Production"
    Application       = "Reporting"
    BusinessUnit      = "Finance"
    DataClassification = "PII"
    "cost-center"       = "CC-1100"
    "owner"             = "Finance Platform"
    "environment"       = "Production"
    "business-platform" = "fin"
    "data-classification" = "PII"
    "service-class"     = "Silver"
  }
}
```

The example scope uses a placeholder UUID. Supply the real target scope through your deployment configuration; do not hard-code subscription identifiers in reusable module calls.

## Inputs

| Name | Description |
| --- | --- |
| `client_id` | Client naming identifier; fixed to `nwd`. |
| `platform` | Approved business platform key: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | `development`, `test`, `staging`, `production`, or `disaster-recovery`. |
| `component` | Lowercase component identifier used for logical context. |
| `scope` | Subscription or resource-group ARM ID. |
| `principal_id` | Entra principal object ID; not a secret. |
| `principal_type` | `Group` (default), `ServicePrincipal`, or `ManagedIdentity`; users are excluded. |
| `region` | Context location, restricted to `westeurope` and `northeurope`. The role assignment itself has no region property. |
| `service_class` | `Bronze`, `Silver`, or `Gold`; production requires Silver or Gold. |
| `cost_center` | Approved FIN-PLATFORMS cost center. |
| `tags` | Required governance tag map. Required keys and selected values are validated. Azure RBAC role assignments do not support tags, so the map is not attached to the assignment. |

## Outputs

- `role_assignment_id`: Azure RBAC assignment resource ID.
- `role_definition_name`: Assigned role (`Reader`).
- `principal_id`: Principal object ID.
- `scope`: Assignment scope.

## Standards and patterns

- Applied client controls include `CLI-001`, `CLI-002`, `CLI-007`, `CLI-008`, `CLI-018`, `CLI-020`, `CLI-021`, `CLI-022`, `CLI-023`, `CLI-024`, `CLI-025`, `LOC-Azure`, `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, `POL-SLA-01`, `FIN-PLATFORMS`, `LZ-ORG-01`, `LZ-ORG-02`, `LZ-ORG-04`, `LZ-IAM-01`, `LZ-IAM-02`, `LZ-IAM-03`, `LZ-IAM-04`, `LZ-IAM-05`, `LZ-IAM-06`, `LZ-FIN-02`, `LZ-OPS-03`, `CTL-ID-001`, `CTL-ENV-001`, `CTL-FIN-001`, and `FRAMEWORKS`. Enforcement details are summarized in the generation metadata. Service-class retention and backup policy are workload/platform controls; this IAM assignment creates no backup resources.
- For production, `POL-SLA-01` permits only Silver and Gold. SLA retention values are Silver 30 days and Gold 90 days; Bronze is 7 days and is not production-eligible. These are governance inputs, not backup configurations in this IAM module.
- Follows baseline patterns `PAT-004` Identity Federation and SSO, `PAT-032` Zero Trust Access, `PAT-037` Policy-as-Code Guardrails, and `PAT-045` Governed Cloud Landing Zone. No client-specific patterns were supplied.
- The logical context follows `nwd-<platform>-<env>[-<component>]`. Azure RBAC assignments do not have a configurable name or location; the assignment name is a deterministic UUID derived from its scope, role, and principal.
- The organisation's mandatory tag keys and the additional client-mandated keys are required in `tags`. Since Azure RBAC assignments do not expose tag support, attach the tags to a supported parent resource or use the organisation's governance/tagging process for metadata that cannot be represented on this resource.
- Azure regions are limited to `westeurope` and `northeurope`, matching `LOC-Azure` and the Azure region standard. The organisation's `regions` value of `US` conflicts with this approved Azure EU list and with its data-residency setting; resolve this discrepancy with the Cloud Design Authority before deployment. IAM assignments are not regional, and the `region` input is governance context rather than a resource location.

## Operational considerations

Deploy into the Azure subscription designated for the business platform and environment. The module assumes Entra ID, MFA, PIM/JIT, CyberArk, break-glass monitoring, workload identity federation, audit forwarding to Microsoft Sentinel, and Azure Policy are configured by the landing zone; it does not create or configure those services. Use the existing landing-zone and identity modules for those capabilities rather than duplicating them here. Review the assignment and access approvals through the client's change workflow, and manage all changes through Terraform and the approved pipeline.
