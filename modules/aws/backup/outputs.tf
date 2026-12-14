output "backup_vault_arn" {
  description = "ARN of the encrypted, retention-locked AWS Backup vault."
  value       = aws_backup_vault.this.arn
}

output "backup_plan_arn" {
  description = "ARN of the AWS Backup plan."
  value       = aws_backup_plan.this.arn
}

output "backup_role_arn" {
  description = "ARN of the IAM role assumed by AWS Backup."
  value       = aws_iam_role.backup.arn
}

output "retention_days" {
  description = "Recovery-point retention in days for the selected service class."
  value       = local.retention_days
}

output "kms_key_arn" {
  description = "ARN of the customer-managed KMS key encrypting the backup vault."
  value       = aws_kms_key.backup.arn
}
