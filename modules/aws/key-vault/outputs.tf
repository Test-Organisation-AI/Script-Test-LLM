output "secret_arn" {
  description = "ARN of the Secrets Manager secret container. No secret value is created or returned."
  value       = aws_secretsmanager_secret.this.arn
}

output "secret_name" {
  description = "Name of the Secrets Manager secret container."
  value       = aws_secretsmanager_secret.this.name
}

output "kms_key_arn" {
  description = "ARN of the customer-managed KMS key encrypting the secret."
  value       = aws_kms_key.this.arn
}

output "kms_key_alias" {
  description = "Alias of the customer-managed KMS key."
  value       = aws_kms_alias.this.name
}

output "backup_retention_days" {
  description = "Backup retention expectation for the selected service class; configure it in the organisation backup module."
  value       = local.backup_retention_days
}
