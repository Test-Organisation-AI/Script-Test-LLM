# Regulated SQL database

This stack composes a managed PostgreSQL database, a customer-managed KMS key and secret vault, monitoring resources, and an AWS Backup plan. The KMS key from the key-vault component is supplied to the database and monitoring components. The default service class is Silver, with a small database instance and daily backup schedule.

## Component connection diagram

```text
key_vault.kms_key_arn ──────┬──> sql_database.kms_key_arn
                             └──> monitoring.kms_key_arn

backup ──> backup plan and vault

sql_database ──> endpoint, instance identifier, and database outputs
```

The component interfaces provided for this stack do not include a database identifier input for monitoring or a resource-selection input for backup. Consequently, this stack cannot explicitly connect the database instance to database-specific alarms or confirm that the backup plan selects this database. Review those components' selection behavior before relying on them for regulated-data recovery or database-specific alerting.

## Inputs

All inputs have defaults, so the stack can be deployed without supplying Terraform variable values. The AWS provider must be configured by the caller and its region must match `region` (default `eu-west-2`).

| Input | Default | Purpose |
| --- | --- | --- |
| `name_prefix` | `regulated-sql` | Workload suffix used in component names. |
| `region` | `eu-west-2` | Approved AWS region; also accepted: `eu-west-1`, `eu-central-1`. |
| `business_platform` | `fin` | Approved business-platform code. |
| `environment` | `Development` | Workload environment. |
| `service_class` | `Silver` | Database service class and backup retention tier. |
| `database_name` | `appdb` | Initial PostgreSQL database name. |
| `master_username` | `dbadmin` | Database master username; its password is managed by the database component in Secrets Manager. |
| `instance_class` | `db.t4g.small` | RDS instance class. |
| `allocated_storage` | `20` GiB | Initial database storage. |
| `max_allocated_storage` | `100` GiB | Maximum autoscaled storage. |
| `subnet_ids` | `null` | Optional subnets for a new DB subnet group. |
| `db_subnet_group_name` | `null` | Optional existing DB subnet group. |
| `vpc_id` | `null` | Optional VPC ID for a created security group. |
| `security_group_ids` | `null` | Optional existing database security groups. |
| `backup_schedule` | `cron(0 5 * * ? *)` | Daily AWS Backup schedule at 05:00 UTC. |
| `cross_account_vault_arn` | `null` | Optional cross-account backup destination vault ARN. |
| `tags` | Mandatory keys set to `unassigned` | Tags applied to components; replace placeholders with approved values. |

## Outputs

The stack exposes database name, instance ARN and ID, endpoint and port, database and key-vault KMS key ARNs, key alias and secret metadata, backup plan/vault/role ARNs and retention, and monitoring topic, alarm, log group, and KMS outputs. Secret values and database passwords are not exposed by these stack outputs.

## Deployment notes

With no inputs, the database component uses its default-VPC subnet behavior and creates a database security group with no inbound rules if no existing security group is supplied. A caller-provided landing-zone VPC and private subnet IDs are recommended for deployment into a controlled network. The default tag values are placeholders and must be replaced with approved ownership, cost-centre, application, business-unit, environment, and data-classification values before production use.
