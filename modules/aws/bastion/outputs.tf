output "instance_id" {
  description = "ID of the private bastion EC2 instance."
  value       = aws_instance.this.id
}

output "instance_arn" {
  description = "ARN of the bastion EC2 instance."
  value       = aws_instance.this.arn
}

output "private_ip" {
  description = "Private IP address of the bastion."
  value       = aws_instance.this.private_ip
}

output "security_group_id" {
  description = "ID of the bastion security group."
  value       = aws_security_group.this.id
}

output "log_group_arn" {
  description = "ARN of the CloudWatch log group created for bastion logs. The AMI and instance profile must configure and authorize log delivery."
  value       = aws_cloudwatch_log_group.this.arn
}
