output "instance_id" {
  description = "EC2 instance ID for inventory and backup-policy integration."
  value       = aws_instance.this.id
}

output "private_ip" {
  description = "Private IP address of the administration host."
  value       = aws_instance.this.private_ip
}

output "security_group_id" {
  description = "Security group ID; it has no ingress rules and HTTPS-only egress."
  value       = aws_security_group.this.id
}

output "kms_key_arn" {
  description = "Customer-managed KMS key ARN used for the root volume and session log group."
  value       = local.effective_kms_key_arn
}

output "session_log_group_name" {
  description = "CloudWatch Logs group configured for Session Manager session logging, retained for 90 days."
  value       = aws_cloudwatch_log_group.sessions.name
}

output "session_document_name" {
  description = "Session Manager document name. Callers must select this document when starting a session to use its logging configuration."
  value       = aws_ssm_document.session_logging.name
}

output "backup_retention_days" {
  description = "Retention days associated with the selected client service class; pass this to the existing AWS Backup module/policy."
  value       = local.backup_retention_days
}
