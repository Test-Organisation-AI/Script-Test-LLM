output "database_name" {
  description = "Name of the initial database."
  value       = module.sql_database.database_name
}

output "db_instance_arn" {
  description = "ARN of the managed database instance."
  value       = module.sql_database.db_instance_arn
}

output "db_instance_id" {
  description = "Identifier of the managed database instance."
  value       = module.sql_database.db_instance_id
}

output "database_endpoint" {
  description = "Database connection endpoint hostname."
  value       = module.sql_database.endpoint
}

output "database_port" {
  description = "Database connection port."
  value       = module.sql_database.port
}

output "database_kms_key_arn" {
  description = "KMS key ARN reported by the database component."
  value       = module.sql_database.kms_key_arn
}

output "key_vault_kms_key_arn" {
  description = "KMS key ARN created by the key-vault component and supplied to the database and monitoring components."
  value       = module.key_vault.kms_key_arn
}

output "key_vault_kms_key_alias" {
  description = "KMS key alias created by the key-vault component."
  value       = module.key_vault.kms_key_alias
}

output "key_vault_secret_arn" {
  description = "ARN of the secret created by the key-vault component; this does not expose secret contents."
  value       = module.key_vault.secret_arn
}

output "key_vault_secret_name" {
  description = "Name of the secret created by the key-vault component."
  value       = module.key_vault.secret_name
}

output "backup_plan_arn" {
  description = "ARN of the AWS Backup plan."
  value       = module.backup.backup_plan_arn
}

output "backup_vault_arn" {
  description = "ARN of the AWS Backup vault."
  value       = module.backup.backup_vault_arn
}

output "backup_role_arn" {
  description = "ARN of the IAM role used by the AWS Backup component."
  value       = module.backup.backup_role_arn
}

output "backup_retention_days" {
  description = "Backup component's configured recovery-point retention in days."
  value       = module.backup.retention_days
}

output "monitoring_alarm_topic_arn" {
  description = "ARN of the monitoring component's alarm notification topic."
  value       = module.monitoring.alarm_topic_arn
}

output "monitoring_error_alarm_arn" {
  description = "ARN of the monitoring component's error alarm."
  value       = module.monitoring.error_alarm_arn
}

output "monitoring_log_group_arn" {
  description = "ARN of the monitoring component's log group."
  value       = module.monitoring.log_group_arn
}

output "monitoring_log_group_name" {
  description = "Name of the monitoring component's log group."
  value       = module.monitoring.log_group_name
}

output "monitoring_kms_key_arn" {
  description = "KMS key ARN reported by the monitoring component."
  value       = module.monitoring.kms_key_arn
}
