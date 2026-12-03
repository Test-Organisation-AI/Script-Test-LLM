# AWS IAM role module

Creates one AWS IAM role and, optionally, one customer-managed IAM permissions policy attached to that role. The module does not create IAM users, access keys, identity-provider configuration, logging infrastructure, or a permissions boundary. The caller owns and supplies the trust policy; this makes it possible to integrate with the organisation's approved federation while keeping the trust relationship explicit and reviewable.

## Security and operational behaviour

- Names follow `nwd-<platform>-<environment>[-<component>]`; the default component is `iam`.
- A role is created with no permissions unless `permissions_policy_json` is supplied. Review supplied policy documents for least privilege. An optional externally governed permissions boundary can further constrain permissions.
- Trust policy JSON must parse, but this module cannot establish that its principals and conditions are sufficiently constrained. Use federated/OIDC trust and narrowly scoped conditions; do not use IAM users or long-lived credentials.
- All mandatory organisation and client tag keys are required. The selected platform determines the expected cost center, and both cost-center tag spellings must match it. The service-class tag must match `service_class`.
- Production roles must use Silver or Gold. Backup retention and restore-test controls are not configured here: IAM roles are not backup workloads.
- IAM is a global AWS service. It has no resource region to validate or set. The AWS provider is configured by the caller; this module does not include a provider block.
- IAM does not expose an at-rest encryption, TLS, or public-network-access setting for a role or policy. Do not put personal data or secrets in role names, descriptions, or tags. Audit logging and Sentinel forwarding must be supplied by the organisation's landing zone.

## Inputs

| Name | Required | Description |
| --- | --- | --- |
| `platform` | Yes | Platform short code: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. Used for naming and cost-center validation. |
| `environment` | Yes | `Development`, `Test`, `Staging / UAT`, `Production`, or `Disaster recovery`. |
| `component` | No | Lowercase alphanumeric/hyphen suffix; defaults to `iam`. |
| `assume_role_policy_json` | Yes | Valid JSON trust policy. Restrict principals and conditions to the approved federated workload or AWS service. |
| `permissions_policy_json` | No | Optional valid JSON IAM permissions policy; omitted means no permissions policy is attached. |
| `permissions_boundary_arn` | No | Optional externally managed permissions-boundary ARN. |
| `max_session_duration_seconds` | No | Session limit from 3600 to 43200 seconds; defaults to 3600. |
| `service_class` | Yes | `Bronze`, `Silver`, or `Gold`. Production is limited to Silver or Gold. |
| `tags` | Yes | Map containing non-empty values for all mandatory tag keys. Cost-center and classification values are validated. |

The caller must configure the AWS provider and Terraform backend. Client state requirements call for per-environment, encrypted, locked, versioned state. Existing modules are not provided in the supplied inputs; use the organisation's approved landing-zone, identity, logging, and state components where available rather than duplicating them here.

## Outputs

| Name | Description |
| --- | --- |
| `role_arn` | ARN of the role. |
| `role_name` | Generated role name. |
| `role_unique_id` | AWS unique ID for the role. |
| `permissions_policy_arn` | Optional policy ARN, or `null` if none was created. |

## Example

```hcl
module "application_role" {
  source = "<approved-private-module-registry-path>"

  platform    = "fin"
  environment = "Development"
  component   = "reporting"
  service_class = "Silver"

  # Example trust document is intentionally omitted. Supply a reviewed, narrowly
  # scoped federated/OIDC trust policy suitable for the caller's CI identity.
  assume_role_policy_json = var.reviewed_trust_policy_json
  permissions_policy_json = var.reviewed_permissions_policy_json

  tags = {
    Owner             = "team-platform"
    CostCentre        = "CC-1100"
    Environment       = "Development"
    Application       = "reporting"
    BusinessUnit      = "Finance"
    DataClassification = "Internal"
    owner             = "team-platform"
    cost-center       = "CC-1100"
    environment       = "Development"
    business-platform = "fin"
    data-classification = "Internal"
    service-class     = "Silver"
  }
}
```

Do not commit trust or permissions documents containing secrets; IAM policy documents should not contain credentials. Establish the CI federation trust and pipeline approval controls in the account/landing-zone configuration. IAM audit events must be sent through the central account-level CloudTrail and Sentinel integration.

## Client rules and patterns

Applied IAM-relevant standards include `CLI-001` (nwd naming), `CLI-002` (AWS target), `CLI-007` and `CLI-008` (Entra workforce identity and privileged-access operating model), `CLI-018` (mandatory tagging), `CLI-020` (classification metadata), `CLI-022` and `CLI-023` (Terraform and state requirements), and `CLI-024` / `CLI-025` (support and design approval documentation). `FIN-PLATFORMS` validates the cost-center value and platform mapping. `LZ-FIN-02` tag keys are required. `LZ-IAM-01` through `LZ-IAM-06` are design constraints for the caller's federated trust, permission-set/role model, JIT operations, break-glass process, pipeline identity, and prohibition on local users or long-lived keys; the module does not provision those estate-wide systems. `CTL-ID-001` is supported by creating a role and no user or access-key resources. Service-class tagging and the production Silver/Gold check apply `SLA-Silver`, `SLA-Gold`, and `POL-SLA-01` where relevant; backups and SLA availability controls remain outside this IAM module. `FRAMEWORKS` is an implementation and review requirement, not a certification claim made by this module.

This module follows baseline patterns `PAT-004` (Identity Federation and SSO) and `PAT-032` (Zero Trust Access) by requiring an explicit role trust relationship and supporting narrow permissions and an optional boundary. It does not implement federation, break-glass accounts, central logging, or landing-zone guardrails itself.

## Decisions requiring confirmation

The organisation's region list says `US`, while the AWS location rule `LOC-AWS` and `CLI-003` identify `eu-west-1` and `eu-central-1`; this module cannot resolve that conflict, and IAM itself is global. The client identity and IaC rules refer to `nwd` and GitLab OIDC, while other supplied organisation information names ACMEBank and GitHub Actions. Confirm the authoritative client identifier and CI federation issuer/subject conditions before deployment. The client classification vocabulary (`Confidential`/`Restricted`) also differs from the organisation's listed classifications; tags accept both sets, but the data owner should establish the classification mapping.
