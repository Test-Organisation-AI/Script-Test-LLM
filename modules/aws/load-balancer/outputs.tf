output "load_balancer_arn" {
  description = "ARN of the Application Load Balancer."
  value       = aws_lb.this.arn
}

output "load_balancer_dns_name" {
  description = "DNS name of the Application Load Balancer."
  value       = aws_lb.this.dns_name
}

output "load_balancer_name" {
  description = "Name assigned using the client naming convention."
  value       = aws_lb.this.name
}

output "security_group_id" {
  description = "ID of the load balancer security group."
  value       = aws_security_group.this.id
}

output "target_group_arn" {
  description = "ARN of the HTTPS target group."
  value       = aws_lb_target_group.this.arn
}

output "https_listener_arn" {
  description = "HTTPS listener ARN, or null when certificate_arn is not supplied."
  value       = try(aws_lb_listener.https[0].arn, null)
}
