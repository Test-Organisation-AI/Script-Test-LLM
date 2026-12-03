# Managed SQL database (AWS)

Creates a private PostgreSQL Amazon RDS instance for ACMEBank. The module enables storage encryption with a customer-managed KMS key, TLS enforcement, IAM database authentication, RDS-managed master credentials, CloudWatch log export, backups, and production deletion protection. The caller configures the AWS provider; its region must match `var.region`.

## Usage

```hcl
module "sql_database" {
  source = "<approved-private-module-registry>/sql-database/aws"

  region                 = "eu-west-1"
  business_platform      = "fin"
  environment            = "Production"
  component              = "ledger"
  service_class          = "Gold"
  database_name          = "ledger"
  master_username        = "ledger_admin"
  engine_version         = "16.4"
  parameter_group_family = "postgres16"
  instance_class         = "db.m6g.large"

  private_subnet_ids      = var.private_db_subnet_ids
  vpc_security_group_ids  = [var.database_security_group_id]
  kms_key_arn             = var.database_kms_key_arn
  backup_vault_name       = var.local_backup_vault_name
  immutable_copy_vault_arn = var.immutable_backup_vault_arn
  backup_role_arn         = var.backup_role_arn
  monitoring_role_arn     = var.rds_monitoring_role_arn

  tags = {
    Owner              = "Finance Platform"
    CostCentre         = "CC-1100"
    Environment        = "Production"
    Application        = "Ledger"
    BusinessUnit       = "Finance"
    DataClassification = "PII"
    cost-center        = "CC-1100"
    owner              = "Finance Platform"
    environment        = "Production"
    business-platform  = "fin"
    data-classification = "PII"
    service-class      = "Gold"
  }
}
```

The caller must provision the network, private subnets, security groups, KMS key, AWS Backup IAM role, and backup vaults. The immutable copy vault must be in the separate backup account and have its immutability/lock controls configured. Restrict the supplied security group to approved private application-tier sources. The module does not configure the AWS provider, account placement, remote state, OIDC pipeline roles, or the Sentinel connector.

## Inputs

| Name | Description |
|---|---|
| `region` | Approved AWS region; the caller's AWS provider must use the same region. Defaults to `eu-west-1`. |
| `business_platform` | Approved platform code: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | One of Development, Test, Staging / UAT, Production, or Disaster recovery. |
| `component` | Lowercase component token used in the generated RDS identifier. |
| `service_class` | Bronze, Silver, or Gold; Production allows only Silver or Gold. |
| `database_name`, `master_username` | Initial database name and master username. RDS manages the password in Secrets Manager. `master_username` is sensitive. |
| `engine_version`, `parameter_group_family`, `instance_class` | Compatible PostgreSQL engine, parameter-group family, and RDS instance class. |
| `allocated_storage`, `max_allocated_storage` | Initial and optional autoscaling storage limits. |
| `private_subnet_ids`, `vpc_security_group_ids` | Private network inputs supplied by the caller's network/landing-zone module. At least two subnets are required. |
| `kms_key_arn` | Customer-managed KMS key ARN for database storage, Performance Insights, and database logs. |
| `backup_vault_name`, `immutable_copy_vault_arn`, `backup_role_arn` | In-account vault, separate-account immutable copy vault, and AWS Backup role. |
| `backup_schedule`, `backup_window`, `maintenance_window` | Backup schedule and maintenance windows. |
| `monitoring_interval`, `monitoring_role_arn` | Enhanced Monitoring configuration; a role ARN is required when the interval is nonzero. |
| `tags` | Tag map containing every required organisation and client tag. Cost-center, classification, and service-class values are validated. |

## Outputs

| Name | Description |
|---|---|
| `db_instance_arn` | RDS instance ARN. |
| `db_identifier` | Generated resource identifier. |
| `endpoint`, `port` | Private PostgreSQL endpoint and listener port. |
| `master_user_secret_arn` | ARN only of the RDS-managed master secret; secret contents are never output. |
| `backup_plan_arn` | AWS Backup plan ARN. |

## Client rules and controls applied

- Naming follows `LZ-ORG-04` and `CLI-001`: `nwd-<platform>-<env>-<component>`. `LZ-ORG-01`, `LZ-ORG-02`, and `LZ-ORG-03` require caller-side separate accounts per platform/environment and shared development/test non-production account placement.
- `LOC-AWS` and `CLI-003` restrict the region input to `eu-west-1` or `eu-central-1`. `CLI-021` and `CTL-DAT-001` require personal data to remain in the approved EU estate; residency for replicas and downstream copies must also be verified.
- `CLI-012`, `LZ-KEY-01`, `LZ-KEY-02`, and `CTL-ENC-001` are implemented through the required customer-managed KMS key, encrypted database/logs, TLS-only parameter setting, and caller-managed automatic yearly key rotation. The module does not change KMS key rotation policy.
- `CTL-NET-001`, `LZ-NET-01`, `LZ-NET-03` through `LZ-NET-06`, and `CLI-009`/`CLI-010` are supported by requiring caller-supplied private subnets and security groups; the database is not publicly accessible. Hub routing, Direct Connect/VPN, firewalls, WAF, and segmentation remain landing-zone responsibilities.
- `CTL-ID-001`, `CLI-007`, `CLI-008`, `LZ-IAM-01` through `LZ-IAM-06` are supported with IAM database authentication and RDS-managed credentials. Entra federation, CyberArk/PIM, GitLab OIDC pipeline identity, and denial of IAM user keys are account/pipeline controls, not created here.
- `CTL-BCK-001`, `CLI-017`, and `LZ-BCK-01` through `LZ-BCK-04` are implemented with RDS automated backups and an AWS Backup plan that retains daily backups by class and copies them to the supplied separate-account vault. RDS automated retention is capped at 35 days by AWS; the AWS Backup plan provides 90-day Gold retention. The caller must ensure the destination vault is locked/immutable and test restores at the required class cadence.
- `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, and `POL-SLA-01`: backup retention is 7, 30, and 90 days respectively; Bronze cannot be selected for Production. Silver and Gold use Multi-AZ; Production deletion protection is enabled. Gold's 90-day retention depends on AWS Backup, not RDS native retention.
- `CTL-LOG-001`, `CLI-014`, and `LZ-LOG-01` through `LZ-LOG-03` are supported with PostgreSQL/upgrade CloudWatch log exports and 90-day CloudWatch log groups. Delivery to Microsoft Sentinel and the organisation's immutable one-year log archive must be configured through central account integrations. CloudWatch export does not by itself guarantee PostgreSQL statement-level audit coverage; validate and configure the required database audit extension/settings.
- `CLI-018`, `LZ-FIN-02`, and `CTL-FIN-001` are enforced by required organisation/client tag keys and FIN-PLATFORMS cost-center validation. Budgets, tag policies, and finance approvals remain outside this module.
- `CLI-016`, `CTL-OPS-001`, and `LZ-OPS-01` require caller-side ServiceNow CI registration. `CLI-022`, `CLI-023`, and `LZ-OPS-03` require Terraform pipeline deployment, encrypted/locked/versioned per-environment state, and daily drift checks outside this module.
- `CLI-013`, `LZ-SEC-01` through `LZ-SEC-04`, `LZ-OPS-02`, `CLI-024`, `CLI-025`, `FRAMEWORKS`, and `APR-01` through `APR-06` are operational, account-level, review, or approval requirements: enable GuardDuty/Config/Security Hub and Rapid7 integrations, apply patch/change processes, obtain required design approvals, and record ServiceNow/approval workflow evidence before deployment. This module does not create those estate-wide services.
- `CLI-020` classifications are reflected in the required classification tags. PCI/PII workloads receive encrypted storage and private access; compliance certification still depends on the surrounding controls and operating procedures.

## Region and residency note

The organisation settings list `regions = ["US"]`, which is not an AWS region and conflicts with the explicit approved AWS region rules (`eu-west-1` and `eu-central-1`) and the personal-data EU-residency controls. This module follows the specific AWS location rules and EU residency controls, and does not interpret `US` as an AWS region. Resolve the organisation-region discrepancy with the platform/data-residency owners before deployment. RDS is deployed in the provider-configured region, so `var.region` must match that provider configuration.

## Patterns and AWS practices

This module follows baseline pattern `PAT-020` (managed relational database with HA, automated backups, patching considerations, and private access), `PAT-026` (Multi-AZ availability for Silver/Gold), and `PAT-029` (scheduled backup and separate-account copy; vault immutability is external). It applies AWS Well-Architected security practices with private access, encryption, IAM authentication, and TLS; reliability practices with Multi-AZ placement, automated backups, and deletion protection in Production; operational excellence through CloudWatch exports and Enhanced Monitoring; and cost practices through gp3 storage and configurable storage limits. Confirm engine-version support, KMS permissions, database-specific audit requirements, restore tests, and workload sizing before production use.
