output "backup_vault_arn" {
  description = "ARN of the locked, customer-key-encrypted source backup vault."
  value       = aws_backup_vault.this.arn
}

output "backup_plan_id" {
  description = "ID of the service-class backup plan."
  value       = aws_backup_plan.this.id
}

output "restore_testing_plan_arn" {
  description = "ARN of the scheduled restore testing plan."
  value       = aws_backup_restore_testing_plan.this.arn
}

output "retention_days" {
  description = "Configured retention in days for this service class."
  value       = local.retention_days
}
