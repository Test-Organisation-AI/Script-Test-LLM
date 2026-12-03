# AWS key management and secrets vault

Creates one AWS Secrets Manager secret container and a dedicated AWS KMS customer-managed key. The key has automatic rotation enabled; the secret has a 30-day recovery window. This module does not accept or store a secret value. The caller configures the AWS provider and is responsible for deploying into the approved account and networking foundation.

## Usage

```hcl
module "application_secret" {
  source = "./modules/key-vault"

  region       = "eu-west-1"
  platform     = "fin"
  environment  = "Production"
  component    = "payments-api"
  service_class = "Gold"

  tags = {
    Owner              = "Payments Platform"
    CostCentre         = "CC-1100"
    Environment        = "Production"
    Application        = "Payments"
    BusinessUnit       = "Finance"
    DataClassification = "PCI (card data)"
    cost-center        = "CC-1100"
    owner              = "Payments Platform"
    environment        = "Production"
    business-platform  = "fin"
    data-classification = "PCI (card data)"
    service-class      = "Gold"
  }
}
```

Configure the AWS provider for the same region passed to `region`. The module checks this match and restricts the value to `eu-west-1` or `eu-central-1`. These are the organisation's approved AWS locations; the region-to-location mapping is Ireland and Frankfurt respectively. Resource names follow `nwd-<platform>-<env>[-<component>]`, with environment and component normalized to lowercase hyphenated strings.

## Inputs

| Name | Required | Description |
|---|---:|---|
| `region` | Yes | AWS region; restricted to the approved EU regions and must match the configured AWS provider region. |
| `platform` | Yes | Business platform identifier used in the name and tag, such as `fin` or `eng`. |
| `environment` | Yes | One of Development, Staging / UAT, Production, Test, or Disaster recovery. |
| `service_class` | Yes | Bronze, Silver, or Gold. Production rejects Bronze. |
| `tags` | Yes | Tags including all required organisation and client keys; approved cost-center and classification values are validated. |
| `component` | No | Resource name suffix; defaults to `secrets`. |
| `description` | No | Non-sensitive secret description; defaults to `Managed by Terraform`. |

## Outputs

| Name | Description |
|---|---|
| `secret_arn` | Secrets Manager secret container ARN; not a secret value. |
| `secret_name` | Generated Secrets Manager name. |
| `kms_key_arn` | Customer-managed key ARN. |
| `kms_key_id` | Customer-managed key ID. |
| `kms_alias` | Customer-managed key alias. |

## Client rules applied

- `CLI-001`, `LZ-ORG-04`: names use the client identifier `nwd` and the client's `nwd-<platform>-<env>[-<component>]` convention.
- `LOC-AWS`, `CLI-003`, `CLI-021`, `CTL-DAT-001`: region input validation permits only `eu-west-1` and `eu-central-1`; this keeps personal-data deployments in the approved EU locations.
- `CLI-012`, `LZ-KEY-01`, `CTL-ENC-001`: a dedicated customer-managed KMS key encrypts the secret. KMS automatic key rotation is enabled. The key policy uses the AWS provider's account-root default policy; access must be governed through IAM roles and the client's privileged-access controls.
- `LZ-KEY-02`: KMS automatic rotation is enabled (AWS KMS performs automatic annual rotation for eligible symmetric keys).
- `CLI-018`, `LZ-FIN-02`, `FIN-PLATFORMS`, `CTL-FIN-001`: tag validation requires the organisation's six mandatory tags plus the client-standard keys. Both cost-center spellings must match one of the approved cost centers. Service class and data classification are validated.
- `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, `POL-SLA-01`: service class is required and validated; Production cannot use Bronze. The secret uses a fixed 30-day recovery window. Backup retention policies are outside this secret-container module.
- `LZ-ORG-01`, `LZ-ORG-02`, `LZ-ORG-03`, `CLI-005`: deploy the module in the account for the relevant business platform and environment; the account hierarchy and separation are provided by the AWS landing zone.
- `CLI-007`, `CLI-008`, `LZ-IAM-01`, `LZ-IAM-03`, `LZ-IAM-05`, `LZ-IAM-06`, `CTL-ID-001`: workforce federation, just-in-time privileged access, and pipeline OIDC must be provided by the account/landing zone. The module defines no users, access keys, or static credentials.
- `CLI-014`, `LZ-LOG-01`, `LZ-LOG-02`, `LZ-LOG-03`, `CTL-LOG-001`: the deployment relies on the organisation's central CloudTrail and Sentinel integration for audit events and key-use auditing; the central trail and its retention are not created here.
- `CLI-016`, `LZ-OPS-01`, `CTL-OPS-001`: register the deployed secret and key in ServiceNow/CMDB through the organisation's deployment workflow.
- `CLI-022`, `CLI-023`, `LZ-OPS-03`: this is a Terraform module; callers must use the approved encrypted, locked, versioned, per-environment state backend and pipeline.
- `LZ-SEC-01`, `LZ-SEC-02`, `LZ-SEC-03`, `LZ-SEC-04`, `FRAMEWORKS`: account-level GuardDuty, Config/Security Hub, Rapid7 integration, and SCP guardrails are landing-zone controls, not resources created by this module.
- `APR-01`, `APR-02`, `APR-03`, `APR-04`, `APR-05`, `APR-06`: approval workflow is documented only; follow the applicable platform, finance, security, production-change, and CCoE approvals.

## Pattern applied

- `PAT-034` — Secrets and Key Management: uses Secrets Manager and a customer-managed KMS key with automatic key rotation. Secret-value rotation is not configured by this module; add an approved rotation workflow if required.

## Operational and security dependencies

- Provide the secret value using a separately controlled deployment or application workflow. Do not place secret values in Terraform configuration, variables, outputs, or state. Secrets Manager API activity and KMS key use should be audited through the central CloudTrail trail; secret values are not emitted by CloudTrail.
- Restrict access with least-privilege IAM roles federated through the client's identity and privileged-access model. No resource policy granting public access is created.
- Use the existing network foundation to provide a Secrets Manager interface VPC endpoint and private DNS where private-only access is required. No endpoint or VPC is created here.
- Align the AWS account with the client's per-platform/per-environment landing zone and confirm central logging, Sentinel forwarding, security posture controls, CMDB registration, and approval requirements before production use.
- KMS keys and secret containers incur ongoing service costs. The 30-day KMS deletion window and Secrets Manager recovery window provide a recovery period, not a substitute for backup and recovery testing.

## AWS provider recommendations followed

- Security: encrypt with a customer-managed KMS key and enable automatic key rotation.
- Security: avoid embedding secret material in Terraform and use IAM-based access rather than static credentials.
- Reliability: retain deleted secret containers for 30 days to allow recovery.
- Operational excellence: use stable resource names, tags, and central audit integrations.
