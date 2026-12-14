output "iam_role_arn" {
  description = "ARN of the workload IAM role."
  value       = module.iam.role_arn
}

output "iam_role_id" {
  description = "ID of the workload IAM role."
  value       = module.iam.role_id
}

output "iam_role_name" {
  description = "Name of the workload IAM role."
  value       = module.iam.role_name
}

output "key_vault_kms_key_arn" {
  description = "ARN of the workload customer-managed KMS key."
  value       = module.key_vault.kms_key_arn
}

output "key_vault_kms_key_alias" {
  description = "Alias of the workload KMS key."
  value       = module.key_vault.kms_key_alias
}

output "key_vault_secret_arn" {
  description = "ARN of the secret created by the key-vault component, if present."
  value       = module.key_vault.secret_arn
}

output "key_vault_secret_name" {
  description = "Name of the secret created by the key-vault component, if present."
  value       = module.key_vault.secret_name
}

output "key_vault_backup_retention_days" {
  description = "Backup-retention expectation exposed by the key-vault component."
  value       = module.key_vault.backup_retention_days
}

output "instance_id" {
  description = "EC2 instance ID."
  value       = module.vm.instance_id
}

output "instance_arn" {
  description = "EC2 instance ARN."
  value       = module.vm.instance_arn
}

output "instance_private_ip" {
  description = "Private IP address of the EC2 instance."
  value       = module.vm.private_ip
}

output "instance_resource_name" {
  description = "Resource name assigned to the EC2 instance."
  value       = module.vm.resource_name
}

output "instance_security_group_id" {
  description = "Security group ID created for the VM."
  value       = module.vm.security_group_id
}

output "instance_profile_name" {
  description = "Instance profile attached to the VM."
  value       = module.vm.instance_profile_name
}

output "vm_kms_key_arn" {
  description = "KMS key ARN reported by the VM component for its encrypted storage."
  value       = module.vm.kms_key_arn
}

output "vm_backup_retention_days" {
  description = "Backup-retention expectation exposed by the VM component."
  value       = module.vm.backup_retention_days
}

output "monitoring_alarm_topic_arn" {
  description = "SNS topic ARN used by the monitoring component."
  value       = module.monitoring.alarm_topic_arn
}

output "monitoring_error_alarm_arn" {
  description = "ARN of the monitoring error alarm."
  value       = module.monitoring.error_alarm_arn
}

output "monitoring_log_group_arn" {
  description = "ARN of the monitoring log group."
  value       = module.monitoring.log_group_arn
}

output "monitoring_log_group_name" {
  description = "Name of the monitoring log group."
  value       = module.monitoring.log_group_name
}

output "monitoring_kms_key_arn" {
  description = "KMS key ARN reported by the monitoring component."
  value       = module.monitoring.kms_key_arn
}

output "backup_plan_arn" {
  description = "ARN of the AWS Backup plan."
  value       = module.backup.backup_plan_arn
}

output "backup_role_arn" {
  description = "ARN of the AWS Backup service role."
  value       = module.backup.backup_role_arn
}

output "backup_vault_arn" {
  description = "ARN of the AWS Backup vault."
  value       = module.backup.backup_vault_arn
}

output "backup_kms_key_arn" {
  description = "KMS key ARN reported by the backup component."
  value       = module.backup.kms_key_arn
}

output "backup_retention_days" {
  description = "Configured backup retention in days."
  value       = module.backup.retention_days
}
