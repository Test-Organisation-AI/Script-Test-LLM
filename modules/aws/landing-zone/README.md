# AWS landing zone baseline

This module creates an AWS Organization with consolidated features enabled, a `Workloads` OU and environment OUs, caller-specified workload accounts, an SCP attached to each environment OU, and an organization-wide multi-region CloudTrail trail. It is an account and governance scaffold, not a complete AWS Control Tower deployment or a substitute for centrally operated identity, network, security, backup, or SIEM services.

## Prerequisites and operational scope

- Run from the AWS Organizations management account with permissions to create Organizations resources, accounts, SCPs, and an organization CloudTrail trail. The caller configures the AWS provider; configure it in the same approved region supplied through `region`.
- Create or import an AWS Organization only in the intended management account. This module manages the Organization resource and enables SCP policy type; coordinate with existing Organizations and Control Tower governance before applying.
- Provide a separately managed central log archive bucket and customer-managed KMS key. Before applying, configure the bucket policy for organization CloudTrail delivery and the KMS key policy for CloudTrail. The external archive must provide the client-required immutable retention and separate log-archive-account controls.
- Account creation requires a unique, valid email address for every account. The configured `OrganizationAccountAccessRole` is an administrative cross-account role; restrict its use and follow the client's federated, just-in-time access process.
- The module does not provision Control Tower, IAM Identity Center/Entra federation, GitLab OIDC roles, a hub VPC/Transit Gateway, Direct Connect or VPN, AWS Config recorders, GuardDuty/Security Hub organization administration, Sentinel connectors, AWS Backup plans/vaults, budgets, or ServiceNow registration. Integrate these centrally managed services before workload use.
- Account creation and SCP propagation can take time. Do not treat a successful Terraform apply as proof that the full landing-zone controls or account-level integrations are operational.

## Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `region` | `string` | `eu-west-1` | Approved AWS region associated with the deployment. Must be `eu-west-1` or `eu-central-1`; configure the caller's provider consistently. |
| `accounts` | `map(object({ platform = string, environment = string, email = string }))` | — | Accounts to create, keyed by a stable identifier. Platform values are `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. Environment values are `Development`, `Staging / UAT`, `Production`, or `Disaster recovery`. Use one Development account per platform for shared Development/Test. |
| `tags` | `map(string)` | — | Tags for resources and accounts. Requires `Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, `DataClassification`, `cost-center`, `owner`, `environment`, `business-platform`, `data-classification`, and `service-class`. Cost center and classification aliases must agree. |
| `central_log_bucket_name` | `string` | — | Existing central CloudTrail archive bucket name. |
| `central_log_kms_key_arn` | `string` | — | Existing customer-managed KMS key ARN for CloudTrail log encryption. |

## Outputs

| Name | Description |
| --- | --- |
| `organization_id` | AWS Organizations ID. |
| `workloads_ou_id` | Workloads OU ID. |
| `environment_ou_ids` | Environment OU IDs. |
| `account_ids` | Created account IDs keyed by the input map keys. |
| `cloudtrail_arn` | Organization-wide CloudTrail ARN. |
| `guardrail_policy_id` | SCP ID attached to the environment OUs. |

## Example

```hcl
module "landing_zone" {
  source = "./modules/landing-zone"

  region = "eu-west-1"

  accounts = {
    finance_nonprod = {
      platform    = "fin"
      environment = "Development"
      email       = "aws-finance-nonprod@example.invalid"
    }
    finance_prod = {
      platform    = "fin"
      environment = "Production"
      email       = "aws-finance-prod@example.invalid"
    }
  }

  tags = {
    Owner             = "Cloud Platform Operations"
    CostCentre        = "CC-1100"
    Environment       = "Development"
    Application       = "LandingZone"
    BusinessUnit      = "Finance"
    DataClassification = "Internal"
    cost-center       = "CC-1100"
    owner             = "Cloud Platform Operations"
    environment       = "Development"
    business-platform = "fin"
    data-classification = "Internal"
    service-class     = "Silver"
  }

  central_log_bucket_name  = "existing-central-log-archive"
  central_log_kms_key_arn = "arn:aws:kms:eu-west-1:111122223333:key/replace-with-existing-key-id"
}
```

Replace example account emails, tags, and key ARN with approved values. Do not put credentials or secrets in Terraform configuration. The example ARN is illustrative only; account identifiers and key IDs must be supplied by the consuming estate.

## Naming, residency, and service class

Account names follow the client pattern `nwd-<platform>-<env>`; the module creates `Workloads` and environment OUs beneath the Organizations root. `region` is validated against the AWS-approved locations from `LOC-AWS` (`eu-west-1`, `eu-central-1`), with `eu-west-1` as the default. This region constraint does not configure the caller's provider or relocate the central logging bucket/key; verify their locations and policies independently. The SCP denies requests outside the same two AWS regions, subject to its global-service exceptions.

The `service-class` tag must be Bronze, Silver, or Gold, and Production accounts cannot be tagged Bronze. Class-specific backup retention and restore testing (Bronze 7 days/quarterly, Silver 30 days/quarterly, Gold 90 days/monthly) must be implemented in the separate AWS Backup platform. Production service-class eligibility is consistent with the client's Silver/Gold rule. This module does not implement account-level availability targets, backup deletion protection, or zone redundancy.

## Rules and patterns applied

The module implements the AWS-specific account hierarchy and approved-region choices, applies an SCP to environment OUs to deny unapproved regions and selected audit-service disable/delete actions, creates an organization-wide validated CloudTrail trail, requires a supplied customer-managed log key, and validates client and organisation tags. CLI-007/008, CLI-010, CLI-013/014/016/017, LZ-IAM-01 through LZ-IAM-06, LZ-NET-01/03/04/05/06, LZ-SEC-01/02/03, LZ-LOG-02/03, LZ-KEY-02, LZ-BCK-01 through LZ-BCK-04, and LZ-OPS-01 through LZ-OPS-03 require integrations or operational processes outside this module; see prerequisites above. APR-01 through APR-06 are approval workflow requirements and must be enforced by the client's change and deployment process, not by these infrastructure resources.

This module follows baseline patterns PAT-001, PAT-003, PAT-004, PAT-005, PAT-037, and PAT-045. Identity federation, hybrid connectivity, and additional compliance evidence are integration responsibilities. The module is designed to support applicable CIS AWS Foundations, CIS Controls, ISO 27001, GDPR, HIPAA, and PCI-DSS controls; it does not certify compliance.

## Provider recommendations

Uses AWS Organizations SCP guardrails, customer-managed KMS encryption and CloudTrail log-file validation, multi-region organization audit logging, and separate account boundaries. These align with AWS Well-Architected security, reliability, and operational excellence guidance and the AWS Security Reference Architecture. Review SCP effects, central logging permissions, trail delivery, KMS rotation, archive immutability, and alerting continuously. Terraform state must use the organisation's encrypted, locked, versioned Azure Storage backend as configured by the caller; no backend or provider block is included in this module.
