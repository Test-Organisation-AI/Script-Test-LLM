output "instance_id" {
  description = "EC2 instance ID."
  value       = aws_instance.this.id
}

output "private_ip" {
  description = "Instance private IPv4 address."
  value       = aws_instance.this.private_ip
}

output "instance_arn" {
  description = "EC2 instance ARN."
  value       = aws_instance.this.arn
}

output "security_group_id" {
  description = "ID of the module-created security group, which has no ingress rules."
  value       = aws_security_group.this.id
}

output "kms_key_arn" {
  description = "EBS customer-managed KMS key ARN, whether supplied or created."
  value       = var.kms_key_arn != null ? var.kms_key_arn : aws_kms_key.ebs.arn
}

output "instance_profile_name" {
  description = "Instance profile name in use by the VM."
  value       = var.instance_profile_name != null ? var.instance_profile_name : aws_iam_instance_profile.this.name
}

output "backup_retention_days" {
  description = "Required retention to configure in the existing AWS Backup module for the selected service class."
  value       = local.backup_retention_days
}

output "resource_name" {
  description = "Generated nwd-platform-environment-component resource name."
  value       = local.name
}
