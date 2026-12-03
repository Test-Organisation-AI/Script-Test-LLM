output "db_instance_arn" {
  description = "ARN of the PostgreSQL RDS instance."
  value       = aws_db_instance.this.arn
}

output "db_identifier" {
  description = "Generated RDS identifier following the nwd-<platform>-<env>-<component> convention."
  value       = aws_db_instance.this.identifier
}

output "endpoint" {
  description = "Private database endpoint hostname."
  value       = aws_db_instance.this.address
}

output "port" {
  description = "PostgreSQL listener port."
  value       = aws_db_instance.this.port
}

output "master_user_secret_arn" {
  description = "ARN of the RDS-managed Secrets Manager secret for the master user; secret contents are not output."
  value       = try(aws_db_instance.this.master_user_secret[0].secret_arn, null)
}

output "backup_plan_arn" {
  description = "ARN of the AWS Backup plan for this database."
  value       = aws_backup_plan.this.arn
}
