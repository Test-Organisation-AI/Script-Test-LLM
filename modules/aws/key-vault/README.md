# AWS Key Management / Secrets Vault

Creates a dedicated AWS KMS customer-managed key and a Secrets Manager secret container encrypted with that key. The module does not create, accept, or output a secret value; populate and rotate values outside Terraform so they are not stored in Terraform state. The caller configures the AWS provider.

## Usage

```hcl
module "application_secret" {
  source = "<approved-private-module-registry-source>"

  region            = "eu-west-2"
  business_platform = "ent"
  environment       = "Development"
  component         = "payments-api"
  service_class     = "Silver"

  tags = {
    Owner               = "Platform Team"
    CostCentre          = "CC-1300"
    Environment         = "Development"
    Application         = "Payments"
    BusinessUnit        = "Enterprise"
    DataClassification  = "Internal"
    owner               = "Platform Team"
    cost-center         = "CC-1300"
    environment         = "Development"
    business-platform   = "ent"
    data-classification = "Internal"
    service-class       = "Silver"
  }
}
```

## Inputs

| Name | Default | Description |
|---|---|---|
| `region` | `eu-west-2` | Approved AWS region. The caller's AWS provider region must match. |
| `business_platform` | `ent` | Platform code: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | `Development` | Approved environment. |
| `component` | `key-vault` | Lowercase component in the resource name. |
| `service_class` | `Silver` | `Bronze`, `Silver`, or `Gold`; production permits only Silver or Gold. |
| `tags` | Required keys with defaults | Tags map. All listed organisation and client tag keys must be present and consistent. Cost centre must be an approved platform cost centre. |

The generated name follows `nwd-<platform>-<env>[-<component>]`, with environment slugs `dev`, `uat`, `prod`, `test`, and `dr`. The default region is `eu-west-2`; variable validation allows only `eu-west-2`, `eu-west-1` and `eu-central-1`, and a resource precondition checks that the caller's configured provider region matches.

## Defaults and integration

- When no key ID is supplied, this module creates a dedicated customer-managed KMS key and alias. Key rotation is enabled annually; KMS key deletion has a 30-day waiting period.
- The secret container is encrypted with that key and has a 30-day recovery window. Secret values must be written through an approved secrets-management workflow outside this module and Terraform state.
- The output `backup_retention_days` maps Bronze/Silver/Gold to 7/30/90 days. It is an expectation for the separate AWS Backup policy, not a backup created by this module. Use `modules/aws/backup` for backup policies and immutable copies.
- The existing `modules/aws/key-vault` is the organisation's established shared key-vault module. Review and prefer that module where its interface and lifecycle meet the workload need; this module provides a dedicated secret container and key and should not be deployed alongside it for the same secret/key purpose.
- This module does not create IAM users, policies, private endpoints, CloudTrail, Sentinel forwarding, ServiceNow CIs, or an AWS landing zone. Use the existing IAM, monitoring, and landing-zone modules and organisation controls to grant federated role access, restrict access to approved private paths, send key/secret audit events through the organisation CloudTrail trail to Sentinel, register the CI in ServiceNow, and apply backup and restore testing.

## Rules and patterns applied

- Location and naming: `LOC-AWS`, `CLI-003`, `LZ-ORG-04`, and `CLI-001` are reflected by region validation and the fixed `nwd` naming prefix.
- Key and data protections: `CLI-012`, `LZ-KEY-01`, `LZ-KEY-02`, and `CTL-ENC-001` are reflected by customer-managed KMS encryption and automatic yearly key rotation. Encryption is always enabled, including for Confidential, PII, and PCI-classified data.
- Tags and service class: `CLI-018`, `LZ-FIN-02`, `FIN-PLATFORMS`, `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, and `POL-SLA-01` are represented by required tag keys, cost-centre validation, service-class tagging, and the production-class validation. The backup retention output maps to class expectations; backup configuration remains external.
- Governance and operations: `CLI-007`, `CLI-008`, `CLI-014`, `CLI-016`, `CLI-020`, `CLI-021`, `CLI-022`, `CLI-023`, `CLI-024`, `CLI-025`, `CTL-ID-001`, `CTL-LOG-001`, `CTL-BCK-001`, `CTL-FIN-001`, `CTL-DAT-001`, `CTL-OPS-001`, `LZ-IAM-01`, `LZ-IAM-03`, `LZ-IAM-06`, `LZ-LOG-01`, `LZ-LOG-02`, `LZ-LOG-03`, `LZ-BCK-01`, `LZ-BCK-02`, `LZ-BCK-03`, `LZ-BCK-04`, `LZ-OPS-01`, and `LZ-OPS-03` are operational requirements documented above: federated access, no static credentials, central logs, backup, CMDB registration, private Terraform state, and pipeline-only changes must be supplied by the platform stack.
- Approval workflow is documented, not implemented as infrastructure: `APR-01`, `APR-02`, `APR-03`, `APR-04`, `APR-05`, and `APR-06`.
- Baseline patterns followed: `PAT-034` (Secrets and Key Management) and `PAT-045` (Compliance-Ready Cloud Landing Zone). Their key rotation, audit, customer-managed encryption, and PCI/ISO guardrail intent inform this module; landing-zone controls remain external.

## Provider recommendations

This module follows AWS Well-Architected security practices by encrypting the secret with a customer-managed KMS key and enabling key rotation; reliability and operational practices by enabling secret recovery and exposing class-based backup retention expectations; and cost practices by creating a single key and secret container for the declared component. Central audit logging and IAM least privilege must be completed in the caller's AWS environment.

## Outputs

`secret_arn`, `secret_name`, `kms_key_arn`, `kms_key_alias`, and `backup_retention_days` are available to workload and platform stacks. Do not pass secret values through Terraform outputs.
