# Managed SQL Database (AWS)

Creates a private Amazon RDS for PostgreSQL database and supporting parameter group, CloudWatch log group, and AWS Backup plan/selection. The database uses an existing customer-managed KMS key, IAM database authentication, RDS-managed master credentials, forced TLS, and PostgreSQL audit log export. Gold databases use Multi-AZ; Production databases have deletion protection.

## Naming and region

The identifier is built in locals as `nwd-<platform>-<environment>[-<component>]`; supported environment names map to lowercase slugs (`Staging / UAT` becomes `staging`, and `Disaster recovery` becomes `dr`). AWS deployment is restricted to `eu-west-1` (Ireland) and `eu-central-1` (Frankfurt), matching the approved AWS locations and EU residency requirement. The caller must configure its AWS provider for the same `region` input; a precondition checks that match. This module does not configure a provider or create accounts/VPCs.

## Inputs

| Input | Description |
|---|---|
| `region` | Approved AWS region; must match the caller's provider. |
| `platform` | Approved platform code: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | One of the supported organisation environments. Bronze is rejected for Production. |
| `component` | Lowercase component suffix used in the generated identifier. |
| `service_class` | Bronze, Silver, or Gold; controls backup retention and Gold Multi-AZ. |
| `engine_version` | PostgreSQL engine version. Select a version supported in the chosen region. |
| `instance_class` | RDS instance class appropriate for the workload. |
| `database_name`, `master_username` | Initial database and master login name. RDS generates and manages the password in Secrets Manager. Prefer IAM database authentication for application access; do not distribute the master secret to applications. |
| `kms_key_id` | Existing customer-managed KMS key for database, snapshots, and CloudWatch logs. Key policy, yearly automatic rotation, and availability are managed by the key owner. |
| `db_subnet_group_name`, `vpc_security_group_ids` | Existing private landing-zone network resources. The security groups must permit only approved private application-tier connections. |
| `allocated_storage_gib`, `max_allocated_storage_gib` | Initial storage and autoscaling ceiling. |
| `backup_vault_name` | Existing in-account AWS Backup vault. |
| `immutable_backup_vault_arn` | Existing immutable backup vault in the separate backup account. |
| `backup_role_arn` | Existing AWS Backup role authorized for backup and cross-account copy. |
| `backup_schedule` | AWS Backup cron schedule; defaults to daily at 05:00 UTC. |
| `backup_window`, `maintenance_window` | Preferred RDS automated-backup and maintenance windows. |
| `tags` | Tag map with non-empty organisation and client-required keys. Cost-center values and service-class consistency are validated. |

## Outputs

`database_arn`, `database_identifier`, `endpoint`, `port`, `backup_plan_id`, and `postgresql_log_group_name`. No passwords or secret values are output.

## Client rules and patterns

The module enforces the approved AWS region, the `nwd` naming convention and platform/environment naming inputs, required tags and approved FIN-PLATFORMS cost centers, private-only database access, customer-managed-key encryption, TLS, IAM database authentication, service-class backup retention, Gold Multi-AZ, and Production deletion protection. It configures the backup plan to retain Bronze/Silver/Gold recovery points for 7/30/90 days and copies them to the supplied immutable vault. RDS automated backups provide point-in-time recovery, subject to RDS's 35-day maximum retention.

The module implements the managed relational database and multi-AZ intent of baseline patterns PAT-020 and PAT-026 (Multi-AZ is enabled for Gold). It follows AWS Well-Architected security, reliability, performance efficiency, cost optimisation, operational excellence, and sustainability guidance, and the AWS Security Reference Architecture: encryption, private networking, managed authentication, audit logging, recoverable backups, and storage autoscaling.

## Usage

```hcl
module "sql_database" {
  source = "./modules/sql_database"

  region                 = "eu-west-1"
  platform               = "fin"
  environment            = "Production"
  component              = "ledger"
  service_class          = "Gold"
  engine_version         = "16.4"
  instance_class         = "db.r6g.large"
  database_name          = "ledger"
  master_username        = "dbadmin"
  kms_key_id             = var.database_kms_key_arn
  db_subnet_group_name   = var.private_db_subnet_group
  vpc_security_group_ids = var.database_security_group_ids

  backup_vault_name         = var.backup_vault_name
  immutable_backup_vault_arn = var.immutable_backup_vault_arn
  backup_role_arn            = var.backup_role_arn

  tags = {
    Owner               = "Payments Platform"
    CostCentre          = "CC-1100"
    Environment         = "Production"
    Application         = "Ledger"
    BusinessUnit        = "Finance"
    DataClassification  = "Confidential"
    cost-center         = "CC-1100"
    owner               = "Payments Platform"
    environment         = "Production"
    business-platform   = "fin"
    data-classification = "Confidential"
    service-class       = "Gold"
  }
}
```

The key, private subnet group, security groups, AWS Backup vaults, backup IAM role, provider configuration, and state backend are external prerequisites. Use the organisation's per-environment encrypted, locked, and versioned Terraform state and its federated CI/CD identity. Apply database schema/bootstrap changes through the approved pipeline. Install/enable the `pgaudit` extension in the database after provisioning. PostgreSQL logs are retained in CloudWatch for 90 days; connect the account's log forwarding/CloudTrail architecture to Microsoft Sentinel and the immutable log archive. Confirm the separate-account destination vault has vault lock and the required cross-account KMS/IAM permissions. AWS Backup restore testing, ServiceNow CMDB registration, design approval, monitoring/alert routing, and operational support remain part of the platform deployment workflow.

`existing_modules` was empty in the supplied inputs; the module therefore accepts existing network and key resources as inputs rather than creating them. Review engine-version availability, sizing/cost, backup schedule and recovery objectives, KMS key policy/rotation, and AWS Backup vault policies before production use.
