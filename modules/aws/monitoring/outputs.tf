output "log_group_name" {
  description = "Name of the protected CloudWatch Logs group."
  value       = aws_cloudwatch_log_group.this.name
}

output "log_group_arn" {
  description = "ARN of the CloudWatch Logs group."
  value       = aws_cloudwatch_log_group.this.arn
}

output "kms_key_arn" {
  description = "ARN of the customer-managed KMS key encrypting the log group."
  value       = aws_kms_key.logs.arn
}

output "subscription_filter_name" {
  description = "Name of the central logging subscription filter."
  value       = aws_cloudwatch_log_subscription_filter.central.name
}
