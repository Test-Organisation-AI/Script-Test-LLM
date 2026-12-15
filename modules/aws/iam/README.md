# AWS IAM role module

Creates a tagged AWS IAM role with an optional inline permissions policy, optional permissions boundary, and narrowly constrained AWS-principal or OIDC trust. It creates no IAM users, access keys, OIDC providers, or secrets. The default trust condition is deliberately unconfigured and cannot be assumed by a real principal; wire approved trust inputs before relying on the role.

## Important existing module

The inventory already contains `modules/aws/iam`. Review and reuse or extend that module rather than introducing a duplicate implementation. This module specification covers a role and optional inline policy; reconcile it with the existing module's interface and controls before adoption.

## Usage

```hcl
module "workload_role" {
  source = "./modules/aws/iam-role"

  business_platform = "fin"
  environment       = "production"
  component         = "payments-api"
  region            = "eu-west-2"

  # Supply an approved, existing principal. For pipeline federation, instead
  # supply the existing OIDC provider ARN and exact approved subject claims.
  trusted_principal_arns = [var.approved_deployer_role_arn]

  tags = {
    Owner               = "payments-team"
    CostCentre          = "CC-1100"
    Environment         = "production"
    Application         = "payments-api"
    BusinessUnit        = "Finance"
    DataClassification  = "Confidential"
    owner               = "payments-team"
    cost-center         = "CC-1100"
    environment         = "production"
    business-platform   = "fin"
    data-classification = "Confidential"
    service-class       = "Gold"
  }

  policy_statements = [{
    sid       = "ReadSpecificBucket"
    actions   = ["s3:GetObject"]
    resources = [var.approved_bucket_object_arn]
  }]
}
```

The caller configures the AWS provider and its authentication. Do not put credentials in Terraform configuration. The organisation records Azure Storage as the state backend while client rule `CLI-023` requires encrypted, locked, versioned state; configure and verify the backend and locking in the consuming root module. This child module does not configure a backend.

## Inputs

| Name | Default | Description |
|---|---|---|
| `region` | `eu-west-2` | Deployment context; validated against approved AWS locations. IAM is global. |
| `business_platform` | `ent` | Approved platform ID: fin, hr, eng, mfg, ops, prc, cus, or ent. |
| `environment` | `development` | Environment included in the role name; production requires Silver or Gold service class. |
| `component` | `iam-role` | Role name component. |
| `description` | ACME workload description | Role description. |
| `max_session_duration` | `3600` | Role session duration in seconds. |
| `trusted_principal_arns` | `[]` | Exact AWS IAM principals allowed to assume the role. Empty uses a non-existent role ARN as a safe fallback. |
| `oidc_provider_arn` | `null` | ARN of an existing OIDC provider; no provider is created. |
| `oidc_condition_key` | `token.actions.githubusercontent.com` | OIDC issuer host/path for IAM condition keys. |
| `oidc_subjects` | `[]` | Exact permitted `sub` claims; required when OIDC is enabled. |
| `permissions_boundary_arn` | `null` | Optional existing permissions-boundary policy ARN. No boundary is created. |
| `policy_statements` | `[]` | Inline permissions; defaults to no permissions and rejects wildcard actions/resources. |
| `tags` | Required-key placeholder map | Role tags. Must contain all organisation/client required keys and approved tag values. |

Every input has a default. The default role is therefore creatable but not assumable by a real principal and has no granted permissions. `permissions_boundary_arn` is omitted when null; an existing boundary must be wired in if required by the account baseline. The OIDC provider is not looked up or created; pass its ARN and exact subjects only after the landing-zone identity owners approve them.

## Outputs

- `role_name`: role name.
- `role_arn`: role ARN.
- `role_id`: role ID.

## Rules and patterns

- AWS role naming follows `nwd-<platform>-<env>[-<component>]`; the client identifier is `nwd`.
- The region input is restricted to `eu-west-2`, `eu-west-1` and `eu-central-1`. IAM is global, so this is a deployment-context validation, not a regional placement control.
- Trust defaults to a non-functional condition, policies default to none, and wildcard action/resource grants are rejected. Use IAM Identity Center federated access, CyberArk/Entra PIM for privileged access, and OIDC workload federation rather than static keys.
- Organisation tags (`Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, `DataClassification`) and client tags (`owner`, `cost-center`, `environment`, `business-platform`, `data-classification`, `service-class`) are required. Both cost-center forms are validated against the approved platform cost centers. Production tags must use Silver or Gold. The two tag-key conventions are preserved because the client and organisation inputs specify different spellings.
- Service class tags are metadata for the estate's backup policies; this IAM module does not create backup plans, retention, vaults, or deletion protection. IAM roles do not provide zone redundancy or resource deletion protection.
- Encryption at rest, customer-managed keys, TLS, central audit/SIEM forwarding, and immutable audit retention are account/platform controls rather than IAM role properties. Apply them through the approved landing zone and key/logging modules; do not treat this role as evidence that those controls are configured.
- Every deployment must be registered in ServiceNow/CMDB and changes must follow the approved Terraform pipeline. Approval gates and CMDB registration are operational workflow requirements, not resources created here.
- The client lists GitHub Actions as its CI/CD platform, while confirmed rule `CLI-022` and landing-zone rule `LZ-IAM-05` specify Terraform in GitLab and GitLab OIDC. Resolve this conflict with the Cloud Design Authority before choosing the OIDC issuer and subject claims.
- Baseline patterns followed: `PAT-004` (federated identity and SSO principles) and `PAT-032` (least-privilege, continuously verified access). This module does not implement the landing zone, identity provider, or network controls themselves.
- Follow the AWS Well-Architected Security pillar (least privilege, federation, no long-lived keys), Operational Excellence (Terraform-managed changes and auditable role outputs), and Cost Optimization (no default permissions or unnecessary resources), alongside the AWS Security Reference Architecture.

## Applied approvals and operational checks

Follow the client's approval workflow before production use: `APR-01` Platform Owner for monthly cost above €500; `APR-02` Finance Officer for the stated cost/budget thresholds; `APR-03` Security Officer for internet- or partner-facing requests; `APR-04` Product Owner for qualifying production changes; `APR-05` CCoE for time-bound pattern deviations; and `APR-06` CCoE for new patterns. This module does not implement those workflow gates. Confirm account placement, pipeline trust, mandatory tags, and CMDB registration with the Cloud Design Authority and platform owners before deployment.
