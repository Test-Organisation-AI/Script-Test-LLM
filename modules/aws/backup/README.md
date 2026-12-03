# AWS Backup module

Creates an AWS Backup vault with customer-managed KMS encryption and vault lock, a service-class-tag-selected backup plan, a copy to a separate backup account, scheduled restore testing, and SNS notifications for backup, copy, or restore failures. Names follow `nwd-<platform>-<environment>-<component>`. Configure the caller's AWS provider for the same region supplied to `region`; this module does not configure a provider.

## Inputs

| Name | Description |
|---|---|
| `region` | Must be `eu-west-1` or `eu-central-1`; must match the caller's AWS provider region. |
| `business_platform` | Approved code: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | `Development`, `Staging / UAT`, `Production`, `Test`, or `Disaster recovery`. |
| `name_component` | 1-20 lowercase letters, digits, or hyphens. |
| `service_class` | `Bronze`, `Silver`, or `Gold`; Production permits only Silver or Gold. |
| `kms_key_arn` | Customer-managed KMS key ARN for the source vault. |
| `destination_vault_arn` | Destination backup-account vault ARN. The destination must be in an approved EU region, immutable, and configured to trust the source account. |
| `backup_service_role_arn` | Existing AWS Backup service role ARN. |
| `restore_testing_role_arn` | Existing restore-testing role ARN. |
| `restore_test_resource_type` | AWS Backup resource type used by the restore test selection. |
| `restore_test_resource_arns` | Non-empty list of protected resource ARNs to test. |
| `notification_topic_arn` | SNS topic ARN whose subscribers/integration deliver alerts to ServiceNow and the organisation's monitoring/SIEM workflow. |
| `tags` | Tag map including all mandatory keys. Cost-center values and classification values are validated; `service-class` must match the selected class. |

The required tag keys are `Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, `DataClassification`, `owner`, `cost-center`, `environment`, `business-platform`, `data-classification`, and `service-class`. The duplicate-looking keys preserve the organisation's mandatory tag names as well as the client's separately specified tag standard. `CostCentre` and `cost-center` are restricted to the approved FIN-PLATFORMS codes.

## Outputs

- `backup_vault_arn`: source vault ARN.
- `backup_plan_id`: backup plan ID.
- `restore_testing_plan_arn`: restore testing plan ARN.
- `retention_days`: retention selected for the service class.

## Rules and patterns applied

- `LOC-AWS`, `CLI-003`, `CLI-021`, and `CTL-DAT-001`: region input is limited to the approved EU AWS locations; the caller must use that same region. Cross-region copies must also remain in the approved EU estate.
- `LZ-ORG-04`, `CLI-001`: resource names use the `nwd-<platform>-<environment>-<component>` convention.
- `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, `POL-SLA-01`, `LZ-BCK-03`, and `CTL-BCK-001`: Bronze/Silver/Gold retention is 7/30/90 days; Production requires Silver or Gold. Bronze backups run daily; Silver and Gold backups run hourly.
- `CLI-012`, `LZ-KEY-01`, `LZ-KEY-02`, `CTL-ENC-001`, `PAT-BCDR-001-R03`: a customer-managed KMS key is required for the source vault. Key ownership and yearly automatic rotation must be maintained under the organisation's KMS controls.
- `CLI-017`, `LZ-BCK-01`, `LZ-BCK-02`, `PAT-BCDR-001-R02`, `PAT-029`: backups copy to a separate-account vault. The destination vault's immutability, key, and access policy are external prerequisites.
- `PAT-BCDR-001-R01`, `CLI-018`, `LZ-FIN-02`, `FIN-PLATFORMS`, `CTL-FIN-001`: backup selection is by `service-class` tag and required tags and cost centers are validated. Protected source resources must carry the matching `service-class` tag.
- `PAT-BCDR-001-R04`, `CTL-BCK-001`: a restore-testing plan is scheduled quarterly for Bronze/Silver and monthly for Gold. Configure supported resource ARNs and an appropriately scoped role. AWS Backup records test job outcomes; operational teams must retain and review those results.
- `PAT-BCDR-001-R06`: vault lock prevents deletion before the configured minimum retention. AWS Backup vault lock does not implement an approval workflow or guarantee two-person authorization; apply the organisation's separate privileged-access controls.
- `PAT-BCDR-001-R07`, `CLI-016`, `CTL-OPS-001`: job-failure notifications go to the supplied SNS topic; the topic's subscribers must deliver them to ServiceNow and register/manage the relevant CIs.
- `CLI-014`, `LZ-LOG-01`, `LZ-LOG-02`, `LZ-LOG-03`, `CTL-LOG-001`, `FRAMEWORKS`: audit, backup, and security events must be forwarded through the existing organisation-wide CloudTrail/logging integration to Microsoft Sentinel, retaining logs according to the 90-day hot/one-year archive policy. This module does not create a trail, log archive, or SIEM connector.
- `CLI-008`, `CLI-022`, `CLI-023`, `CLI-024`, `CLI-025`, `LZ-ORG-01`, `LZ-ORG-02`, `LZ-ORG-03`, `LZ-IAM-03`, `LZ-IAM-05`, `LZ-IAM-06`, `LZ-OPS-01`, `LZ-OPS-03`: use federated, short-lived pipeline access and externally managed roles; deploy per platform/environment account through the approved Terraform pipeline, maintain separated environments and state, register CIs, and use the Cloud Design Authority and support process. These organisation-wide controls are not provisioned by this resource module.
- `APR-01` through `APR-06`: follow the documented Platform Owner, Finance Officer, Security Officer, Product Owner, and CCoE approval workflow when applicable; approvals are not infrastructure resources.
- `PAT-029` (Backup and Restore) and `PAT-027` (Pilot Light / Warm Standby): scheduled encrypted backups and a separate-region copy support recovery preparation. A tested workload failover is not created here.

## Usage

```hcl
module "backup" {
  source = "./modules/backup"

  region                    = "eu-west-1"
  business_platform         = "fin"
  environment               = "Production"
  name_component            = "payments"
  service_class             = "Gold"
  kms_key_arn               = var.backup_kms_key_arn
  destination_vault_arn     = var.destination_backup_vault_arn
  backup_service_role_arn   = var.backup_service_role_arn
  restore_testing_role_arn  = var.restore_testing_role_arn
  restore_test_resource_type = "EBS"
  restore_test_resource_arns = var.restore_test_resource_arns
  notification_topic_arn    = var.backup_notifications_topic_arn

  tags = {
    Owner              = "Payments"
    CostCentre         = "CC-1100"
    Environment        = "Production"
    Application        = "Payments"
    BusinessUnit       = "Finance"
    DataClassification = "Confidential"
    owner              = "Payments"
    cost-center        = "CC-1100"
    environment        = "Production"
    business-platform  = "fin"
    data-classification = "Confidential"
    service-class      = "Gold"
  }
}
```

Supply ARNs and role policies through the approved estate configuration; do not put credentials in Terraform. Verify that the destination vault is in an approved EU region, is locked and encrypted with its own customer-managed key, and allows the source account to copy recovery points. Configure the SNS topic integration and test restore outcomes, cross-account recovery, and workload failover before production use.
