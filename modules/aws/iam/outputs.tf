output "role_name" {
  description = "Name of the created IAM role."
  value       = aws_iam_role.this.name
}

output "role_arn" {
  description = "ARN of the created IAM role."
  value       = aws_iam_role.this.arn
}

output "policy_arn" {
  description = "ARN of the created customer-managed IAM policy attached to the role."
  value       = aws_iam_policy.this.arn
}
