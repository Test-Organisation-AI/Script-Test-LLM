# AWS Backup module

Creates an AWS Backup vault encrypted with a customer-managed AWS KMS key, a scheduled backup plan, a tag-based selection, and an AWS Backup service role. Vault retention is locked and retention follows the selected service class: Bronze is 7 days, Silver is 30 days, and Gold is 90 days. The default service class is Silver.

The module uses the `nwd-<platform>-<env>-backup` naming convention and defaults to `eu-west-2`. Configure the caller's AWS provider for the same region as `var.region`; the module checks that the selected provider region matches. Approved regions are `eu-west-2` (London), `eu-west-1` (Ireland) and `eu-central-1` (Frankfurt). Although the organisation lists EU and US as broad regions, the approved-location rule and personal-data residency control restrict this module to the listed EU AWS regions.

## Usage

```hcl
module "backup" {
  source = "./modules/aws/backup"

  region           = "eu-west-2"
  business_platform = "fin"
  environment      = "Production"
  service_class    = "Gold"

  tags = {
    Owner                 = "platform-team"
    CostCentre            = "CC-1100"
    Environment           = "Production"
    Application           = "payments"
    BusinessUnit          = "fin"
    DataClassification    = "Confidential"
    "cost-center"         = "CC-1100"
    "owner"               = "platform-team"
    "environment"         = "Production"
    "business-platform"   = "fin"
    "data-classification" = "Confidential"
    "service-class"       = "Gold"
  }

  # Supply the ARN of the locked vault in the separate backup account
  # to enable the cross-account copy action.
  cross_account_vault_arn = "arn:aws:backup:eu-west-1:111122223333:backup-vault:central-backup"
}
```

The example ARN is illustrative only; replace it with the destination vault ARN. No provider configuration or credentials belong in this module. Use the caller's federated deployment identity and the approved Terraform pipeline.

## Inputs

| Name | Default | Description |
|---|---|---|
| `region` | `eu-west-2` | Approved AWS region; must match the AWS provider region. |
| `business_platform` | `fin` | Approved platform code used in naming and tags. |
| `environment` | `Development` | Organisation environment. Production accepts only Silver or Gold. |
| `service_class` | `Silver` | Backup retention class: Bronze 7 days, Silver 30 days, Gold 90 days. |
| `backup_schedule` | `cron(0 5 * * ? *)` | Daily AWS Backup schedule at 05:00 UTC. |
| `cross_account_vault_arn` | `null` | Optional destination vault in the separate backup account. Configure the destination vault, permissions, immutability, and any cross-region design outside this module. |
| `tags` | Mandatory keys with placeholders | Tag map. All organisation and client-required keys must be present; cost centers, classifications, platform, and service class are validated. |

## Outputs

| Name | Description |
|---|---|
| `backup_vault_arn` | Encrypted, retention-locked vault ARN. |
| `backup_plan_arn` | Backup plan ARN. |
| `backup_role_arn` | Role assumed by AWS Backup. |
| `retention_days` | Retention selected for the service class. |
| `kms_key_arn` | Customer-managed KMS key ARN. |

## Defaults and operational dependencies

- When no key input is supplied, the module creates a KMS customer-managed key and alias, enables annual automatic rotation, and prevents Terraform from destroying the key. The vault uses this key. Key ownership, access controls, and recovery procedures remain the responsibility of the client Security team.
- When no role input is supplied, the module creates a narrowly purposed AWS Backup role and attaches the AWS-managed backup and restore service policies.
- AWS Backup selects resources carrying the exact `service-class` tag value. Workload resources must be tagged accordingly; the selection does not discover untagged resources.
- The optional cross-account copy is not enabled when `cross_account_vault_arn` is null. The separate backup account must supply its destination vault, vault lock, permissions, and monitoring. Production adoption must wire this destination to meet the separate-account immutable-copy requirement.
- Vault lock is configured in compliance mode (no changeable-for-days setting) with the selected class retention as its minimum. Compliance-mode vault lock is intentionally difficult or impossible to reverse after AWS's grace period; review retention and recovery requirements before applying. Terraform also prevents destroying the lock configuration.
- Restore-test schedules/results, ServiceNow failure notifications, central Sentinel integration, cross-region failover, and CMDB registration are operational integrations and are not provisioned here. Connect the existing monitoring and backup-account services and evidence restore tests before production approval.
- The organisation already lists `modules/aws/backup`. Reconcile this implementation with that existing module rather than deploying a duplicate backup stack; review its current interface and state before adopting or migrating resources.

## Rules and patterns applied

The module enforces the AWS approved-location restriction, the `nwd` client naming prefix, required organisation and client tags, approved cost centers and data classifications, customer-managed vault encryption, service-class retention, and Silver/Gold-only Production workloads. It follows the AWS backup service and retention decisions; cross-account copy and restore-test operations require the external integrations described above. No internet-facing resources are created.

Applied client rules include `CLI-001`, `CLI-003`, `CLI-012`, `CLI-017`, `CLI-018`, `CLI-020`, `CLI-021`, `LOC-AWS`, `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, `POL-SLA-01`, `FIN-PLATFORMS`, `LZ-BCK-01`, `LZ-BCK-02`, `LZ-BCK-03`, `LZ-BCK-04`, `LZ-KEY-01`, `LZ-KEY-02`, `CTL-ENC-001`, `CTL-BCK-001`, `CTL-DAT-001`, and `PAT-BCDR-001-R01` through `PAT-BCDR-001-R06`. ServiceNow alerting and CMDB registration are documented external dependencies rather than claimed as provisioned controls.

Baseline pattern `PAT-029` (Backup and Restore) is followed through scheduled encrypted backups and a locked vault. The provider recommendations follow AWS Well-Architected security, reliability, cost optimisation, and operational excellence guidance through customer-managed encryption, retention-aligned backups, and tag-based ownership.

Review this module alongside the client approval workflow, the AWS landing zone, and the existing central logging/monitoring and backup-account implementations before production use.
