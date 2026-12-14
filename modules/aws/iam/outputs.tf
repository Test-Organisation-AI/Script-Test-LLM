output "role_name" {
  description = "IAM role name following nwd-<platform>-<env>-<component>."
  value       = aws_iam_role.this.name
}

output "role_arn" {
  description = "ARN of the created IAM role."
  value       = aws_iam_role.this.arn
}

output "role_id" {
  description = "Unique IAM role ID."
  value       = aws_iam_role.this.id
}
