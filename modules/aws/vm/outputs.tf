output "instance_id" {
  description = "EC2 instance ID."
  value       = aws_instance.this.id
}

output "private_ip" {
  description = "Private IP address of the instance."
  value       = aws_instance.this.private_ip
}

output "instance_arn" {
  description = "ARN of the EC2 instance."
  value       = aws_instance.this.arn
}

output "resource_name" {
  description = "Generated resource name following nwd-<platform>-<env>[-<component>]."
  value       = local.resource_name
}

output "backup_retention_days" {
  description = "Retention period required from the external AWS Backup policy for this service class."
  value       = local.backup_retention_days[var.service_class]
}
