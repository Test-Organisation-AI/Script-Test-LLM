output "role_arn" {
  description = "ARN of the created IAM role."
  value       = aws_iam_role.this.arn
}

output "role_name" {
  description = "Generated IAM role name."
  value       = aws_iam_role.this.name
}

output "role_unique_id" {
  description = "AWS unique ID for the created IAM role."
  value       = aws_iam_role.this.unique_id
}

output "permissions_policy_arn" {
  description = "ARN of the optional created permissions policy, or null when no policy was supplied."
  value       = try(aws_iam_policy.this[0].arn, null)
}
