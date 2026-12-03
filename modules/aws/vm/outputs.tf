output "instance_id" {
  description = "EC2 instance ID."
  value       = aws_instance.this.id
}

output "instance_arn" {
  description = "EC2 instance ARN."
  value       = aws_instance.this.arn
}

output "private_ip" {
  description = "Private IP address assigned to the instance."
  value       = aws_instance.this.private_ip
}

output "tags" {
  description = "Effective tags applied to the instance."
  value       = local.tags
}
