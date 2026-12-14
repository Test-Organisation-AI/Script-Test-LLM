output "db_instance_id" {
  description = "RDS database instance identifier."
  value       = aws_db_instance.this.id
}

output "db_instance_arn" {
  description = "RDS database instance ARN."
  value       = aws_db_instance.this.arn
}

output "endpoint" {
  description = "Private database endpoint hostname."
  value       = aws_db_instance.this.address
}

output "port" {
  description = "PostgreSQL connection port."
  value       = aws_db_instance.this.port
}

output "database_name" {
  description = "Initial database name."
  value       = aws_db_instance.this.db_name
}

output "kms_key_arn" {
  description = "Customer-managed KMS key ARN used for storage and log encryption."
  value       = local.effective_kms_key_arn
}
