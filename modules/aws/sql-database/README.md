# AWS SQL database

Creates an Amazon RDS for PostgreSQL instance for ACME Bank. The database is not publicly accessible, has no inbound rules when the module creates its security group, enforces TLS, enables IAM database authentication, encrypts storage and exported logs with a customer-managed KMS key, and exports PostgreSQL and upgrade logs to CloudWatch. Backup retention is 7 days for Bronze, 30 for Silver, and 90 for Gold; Silver and Gold use Multi-AZ, and Production has deletion protection.

## Existing module and integrations

The repository already lists `modules/aws/sql-database`. Reuse and review that module as the authoritative implementation before adding this module; reconcile any differences rather than deploying two implementations of the same capability. The `modules/aws/key-vault`, `modules/aws/backup`, `modules/aws/landing-zone`, and `modules/aws/monitoring` modules are existing integration points. Use the landing-zone module's private subnets and VPC, the key-vault module's customer-managed key where appropriate, the backup module for cross-account immutable AWS Backup copies and restore testing, and the monitoring module for forwarding logs to Microsoft Sentinel. This module does not create those integrations or register ServiceNow configuration items.

## Usage

The caller configures the AWS provider and its region. The configured provider region must match `region` and must be `eu-west-2`, `eu-west-1` or `eu-central-1`.

```hcl
module "sql_database" {
  source = "./modules/aws/sql-database"

  region             = "eu-west-2"
  business_platform  = "fin"
  environment        = "Production"
  service_class      = "Gold"
  subnet_ids         = module.landing_zone.private_subnet_ids
  vpc_id             = module.landing_zone.vpc_id
  security_group_ids = [module.database_security_group.id]
  kms_key_arn        = module.key_vault.database_key_arn

  tags = {
    Owner               = "payments-team"
    CostCentre          = "CC-1100"
    Environment         = "Production"
    Application         = "payments"
    BusinessUnit        = "Finance"
    DataClassification  = "Confidential"
    owner               = "payments-team"
    cost-center         = "CC-1100"
    environment         = "Production"
    business-platform   = "fin"
    data-classification = "Confidential"
    service-class       = "Gold"
  }
}
```

The example's security group is an existing integration input; ensure it allows PostgreSQL only from approved application tiers. When `security_group_ids` is omitted, this module creates a security group with no inbound rules, which is intentionally fail-closed.

## Inputs

| Name | Default | Description |
|---|---|---|
| `region` | `eu-west-2` | Approved AWS region; must match the caller-configured provider region. |
| `client_id` | `nwd` | Client identifier fixed by the naming rule. |
| `business_platform` | `fin` | Approved platform code: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | `Development` | Approved environment; Production gets deletion protection. |
| `component` | `db` | Naming suffix. Resource name follows `nwd-<platform>-<env>[-<component>]`. |
| `database_name` | `appdb` | Initial PostgreSQL database name. |
| `master_username` | `dbadmin` | Master account name. RDS generates and stores its password in AWS Secrets Manager; no password is accepted or output by this module. |
| `service_class` | `Silver` | Bronze/Silver/Gold class controlling retention and Multi-AZ; Bronze is rejected in Production. |
| `instance_class` | `db.t4g.small` | RDS size. Check workload needs and platform quotas before production use. |
| `allocated_storage` | `20` | Initial GiB. |
| `max_allocated_storage` | `100` | Autoscaling storage ceiling in GiB. |
| `subnet_ids` | `null` | Subnets for a created DB subnet group. Null falls back to all subnets found in the default VPC. Supply approved private landing-zone subnets for production. |
| `db_subnet_group_name` | `null` | Existing DB subnet group. Null creates a group from `subnet_ids` or the default VPC fallback. |
| `vpc_id` | `null` | VPC for the created no-inbound security group. Null looks up the default VPC. |
| `security_group_ids` | `null` | Existing security groups. Null creates a security group with no inbound rules. |
| `kms_key_arn` | `null` | Existing customer-managed key. Null creates a KMS key with automatic yearly rotation. |
| `tags` | Required keys with placeholders | Resource tags. Mandatory keys and approved cost-center/classification values are validated. Replace placeholders with workload metadata. |

## Outputs

`db_instance_id`, `db_instance_arn`, private `endpoint`, `port`, `database_name`, and `kms_key_arn` are exported. No database password or secret is output.

## Rules and patterns applied

- Naming uses `nwd-<platform>-<env>[-<component>]`; only approved platforms, environments, and EU AWS regions are accepted.
- Tags include organisation keys (`Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, `DataClassification`) and client-required keys (`owner`, `cost-center`, `environment`, `business-platform`, `data-classification`, `service-class`). Cost centers are checked against the FIN-PLATFORMS values.
- RDS IAM database authentication is enabled. The master password is generated and managed by RDS in Secrets Manager, not provided in Terraform. Use federated workforce access and CyberArk/PIM controls for privileged access; do not distribute the master secret to applications.
- A customer-managed KMS key is used whether supplied or created. Rotation is enabled on a module-created key. TLS is enforced through the PostgreSQL parameter group. Database logs are exported to CloudWatch with 90-day hot retention; Sentinel forwarding must be configured through the existing monitoring integration.
- Service-class backup retention, Multi-AZ, and Production deletion protection are set in this module. Cross-account immutable backup copies, restore drills, budget alerts, CMDB/ServiceNow registration, Rapid7 integration, and production account placement are owned by the listed platform modules and client processes.
- The `PAT-020` managed relational database and `PAT-026` Multi-AZ resilience patterns are followed. `PAT-029` backup-and-restore is a required integration through the existing backup module, not a second backup implementation here.

## Operational notes

The default subnet fallback discovers subnets in the default VPC; these are not guaranteed to be private. `publicly_accessible = false` and the module-created security group has no ingress, but production deployments should use landing-zone private subnets and an approved application-tier security group. The default VPC must exist for fallback lookups. If it does not, provide the relevant subnet, VPC, or security group inputs. The database subnet group needs subnets in at least two Availability Zones.

The database exports PostgreSQL logs and enables connection, disconnection, and DDL statement logging. Confirm with Security that this logging meets the required audit-event coverage, and configure Sentinel forwarding; exporting logs alone does not establish a SIEM connection. Add the database to the client's AWS Backup policy for the required immutable, separate-account copy and test restores according to service class. RDS engine minor availability and workload sizing should be validated in the target account and region before production deployment.

Production deployments must use Silver or Gold and receive the client approval workflow required for cost, production changes, or exceptions. Terraform state encryption, locking, versioning, per-environment separation, GitLab pipeline controls, OIDC trust, and daily drift checks are caller/platform pipeline responsibilities; this module does not configure the caller's backend or identity provider.
