# AWS landing-zone foundation

This module creates an AWS Organization with full feature support, one Organizations OU per configured environment, member accounts under those OUs, and an enabled multi-Region organization CloudTrail trail. Account names follow `nwd-<platform>-<env>`, and the trail sends validated, KMS-encrypted audit logs to a separately managed central log-archive S3 bucket.

This is a Terraform foundation, not a complete deployment of AWS Control Tower or every enterprise landing-zone service. It does not create a hub network, IAM Identity Center configuration, federation, SCP policy content, AWS Config recorders, GuardDuty/Security Hub administration, Sentinel connectors, AWS Backup plans, budgets, or ServiceNow registration. Those services and controls must be delivered through the organisation's approved platform components and verified before production use. No public-facing resources are created by this module.

## Prerequisites and important operational constraints

- Run from an AWS Organizations management account with permissions to create an Organization, OUs, member accounts, and an organization CloudTrail trail. This module creates a new Organization; do not apply it to an account already in an Organization. Importing or adopting an existing Organization is not implemented.
- Configure the caller's AWS provider in the selected `region`. The region variable is validated against `eu-west-1` and `eu-central-1`; this is a validation input and does not configure the caller's provider.
- Create the central audit bucket in the separate log-archive account before applying. Its bucket policy must permit the organization trail to write logs. Configure its encryption, public-access blocks, retention/immutability, and archive controls outside this module.
- Provide a customer-managed KMS key in the selected region. Its key policy must allow CloudTrail encryption and the relevant audit/security principals. Key creation and rotation are outside this module.
- Provide unique, available email addresses for every account. Account creation and deletion have significant operational consequences; account deletion is guarded with `prevent_destroy`.
- Bootstrap and test the caller-managed Terraform backend before use. The organisation specifies Azure Storage account state, per-environment encrypted, locked, versioned state; configure that backend in the root calling configuration, not in this module. Use the approved CI pipeline and short-lived federated credentials; never put credentials in Terraform files.
- Account creation can take time and may be subject to AWS Organizations quotas. Review the plan and account/email mapping carefully.

## Region and residency mapping

The module applies the approved AWS locations from `LOC-AWS` (`eu-west-1` and `eu-central-1`) to the `region` input. This also aligns with the client personal-data EU-location control. The organisation-level `regions` value supplied for this request is `US`, which conflicts with those blocking EU-only requirements; the EU approved locations are used here, and the conflicting organisation setting must be formally reconciled before deployment. The module cannot make US locations compliant with the EU-only rule.

## Inputs

| Name | Type | Required | Description |
|---|---|---:|---|
| `accounts` | `map(object({ platform=string, environment=string, email=string, cost_center=string, service_class=string }))` | Yes | Accounts to create. Environments: `development`, `test`, `staging-uat`, `production`, `disaster-recovery`. Production accepts only `Silver` or `Gold`. Use one entry per platform/environment. |
| `tags` | `map(string)` | Yes | Tags applied to taggable resources. Must include `Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, `DataClassification`, and client keys `owner`, `cost-center`, `environment`, `business-platform`, `data-classification`, `service-class`. Cost-center tags must match one another and an approved cost center. |
| `audit_bucket_name` | `string` | Yes | Existing central audit bucket in the separate log-archive account. |
| `audit_kms_key_arn` | `string` | Yes | Existing customer-managed KMS key ARN in the selected region. |
| `region` | `string` | No | Approved AWS deployment/audit-key region; defaults to `eu-west-1`. |
| `audit_s3_key_prefix` | `string` | No | CloudTrail object prefix; defaults to `nwd/cloudtrail`. |

The FIN-PLATFORMS cost-center allowlist is `CC-1100`, `CC-1200`, `CC-2100`, `CC-3200`, `CC-3100`, `CC-4100`, `CC-4200`, and `CC-1300`. Each account's cost center, environment, platform, and service class override the corresponding account tag values so those tags describe that account. Organisation-wide tags such as owner, application, and classification still come from `tags`.

## Outputs

- `organization_id` and `organization_root_id`: AWS Organizations identifiers.
- `environment_organizational_unit_ids`: environment-to-OU ID map.
- `member_account_ids` and `member_account_names`: account key-to-ID/name maps.
- `organization_trail_arn`: ARN of the organization CloudTrail trail.

## Rules and patterns applied

- Client standards enforced in inputs or resource configuration include `CLI-001` (fixed `nwd` naming prefix), `CLI-002` (AWS-only module), `CLI-012` (customer-managed KMS key required), `CLI-018` (mandatory financial/governance tags), `CLI-020` (classification validation), `CLI-021` (EU-only placement), `CLI-022` (Terraform module), and `CLI-023` (caller-managed state requirements documented).
- `LOC-AWS` restricts the deployment region to the two approved AWS locations. `CLI-003` is consistent with that location allowlist.
- `FIN-PLATFORMS` validates cost centers; `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, and `POL-SLA-01` are reflected in account service-class validation, including the production Silver/Gold restriction. Backup retention by class is not created here and must be implemented by the approved backup platform.
- AWS account placement follows `LZ-ORG-01`, `LZ-ORG-02`, `LZ-ORG-03`, and `LZ-ORG-04`: environment OUs, platform/environment accounts, the configured shared development/test OU, and `nwd-<platform>-<env>` account names. Each distinct environment in `accounts` gets its own OU.
- `LZ-LOG-01`, `LZ-LOG-02`, `LZ-LOG-03`, `CLI-014`, and `CTL-LOG-001` are supported by the organization CloudTrail trail and central bucket destination. Sentinel forwarding, hot/archive retention, and immutability need to be configured on the separate log-archive and SIEM sides.
- `CLI-007`, `CLI-008`, `LZ-IAM-01` through `LZ-IAM-06`, and `CTL-ID-001` are landing-zone prerequisites: workforce federation through IAM Identity Center and Entra ID, JIT/PAM, break-glass handling, pipeline OIDC, and the prohibition on long-lived credentials must be configured and verified outside this module.
- `CLI-009`, `CLI-010`, `LZ-NET-01`, `LZ-NET-03` through `LZ-NET-06`, and `CTL-NET-001` require the separately managed private hub-and-spoke network, central firewall, Direct Connect/VPN paths, segmentation, and enterprise WAF. This module creates no network or public ingress.
- `CLI-013`, `CLI-016`, `CLI-017`, `LZ-SEC-01` through `LZ-SEC-04`, `LZ-KEY-01`, `LZ-KEY-02`, `LZ-BCK-01` through `LZ-BCK-04`, `LZ-FIN-01`, `LZ-FIN-02`, `LZ-OPS-01` through `LZ-OPS-03`, `CTL-ENC-001`, `CTL-BCK-001`, `CTL-FIN-001`, `CTL-DAT-001`, `CTL-ENV-001`, `CTL-OPS-001`, and `FRAMEWORKS` are documented as related landing-zone prerequisites or operational responsibilities. They are not claimed as provisioned by this module. `APR-01` through `APR-06` are workflow approvals and must be handled by the client's change/approval process.
- Baseline patterns followed: `PAT-001` (Organizations and audit foundation), `PAT-003` (environment and workload account segmentation), and `PAT-045` (governed landing-zone starting conditions). The other foundation components described by these patterns are prerequisites, not resources created here.

## Usage

```hcl
module "landing_zone" {
  source = "./modules/landing_zone"

  region = "eu-west-1"

  tags = {
    Owner             = "cloud-platform"
    CostCentre        = "CC-1100"
    Environment       = "shared"
    Application       = "landing-zone"
    BusinessUnit      = "fin"
    DataClassification = "Internal"
    owner             = "cloud-platform"
    cost-center       = "CC-1100"
    environment       = "shared"
    business-platform = "fin"
    data-classification = "Internal"
    service-class     = "Gold"
  }

  accounts = {
    fin-development = {
      platform      = "fin"
      environment   = "development"
      email         = "aws-fin-dev@example.invalid"
      cost_center   = "CC-1100"
      service_class = "Silver"
    }
    fin-production = {
      platform      = "fin"
      environment   = "production"
      email         = "aws-fin-prod@example.invalid"
      cost_center   = "CC-1100"
      service_class = "Gold"
    }
  }

  audit_bucket_name  = "replace-with-existing-central-audit-bucket"
  audit_kms_key_arn  = "arn:aws:kms:eu-west-1:000000000000:key/replace-with-real-key-id"
}
```

Replace all example values with approved inputs. Do not use the example account addresses or key ARN as deployment values. The caller configures the AWS provider and backend; this module contains no provider block or credentials.
