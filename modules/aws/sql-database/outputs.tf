output "database_arn" {
  description = "ARN of the RDS database."
  value       = aws_db_instance.this.arn
}

output "database_identifier" {
  description = "Generated database identifier following the nwd-platform-environment-component convention."
  value       = aws_db_instance.this.identifier
}

output "endpoint" {
  description = "Private RDS endpoint hostname."
  value       = aws_db_instance.this.address
}

output "port" {
  description = "PostgreSQL listener port."
  value       = aws_db_instance.this.port
}

output "backup_plan_id" {
  description = "AWS Backup plan ID configured with the selected service-class retention."
  value       = aws_backup_plan.this.id
}

output "postgresql_log_group_name" {
  description = "CloudWatch log group for PostgreSQL logs, retained for 90 days."
  value       = aws_cloudwatch_log_group.postgresql.name
}
