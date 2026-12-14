output "log_group_name" {
  description = "Name of the CloudWatch application log group."
  value       = aws_cloudwatch_log_group.this.name
}

output "log_group_arn" {
  description = "ARN of the CloudWatch application log group."
  value       = aws_cloudwatch_log_group.this.arn
}

output "kms_key_arn" {
  description = "KMS key ARN protecting the log group."
  value       = local.kms_key_arn
}

output "error_alarm_arn" {
  description = "ARN of the application error metric alarm."
  value       = aws_cloudwatch_metric_alarm.errors.arn
}

output "alarm_topic_arn" {
  description = "SNS topic ARN used for alarm and OK actions. Add an approved notification subscription separately."
  value       = local.alarm_topic_arn
}
