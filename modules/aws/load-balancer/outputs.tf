output "load_balancer_arn" {
  description = "ARN of the Application Load Balancer."
  value       = aws_lb.this.arn
}

output "load_balancer_dns_name" {
  description = "DNS name of the Application Load Balancer."
  value       = aws_lb.this.dns_name
}

output "load_balancer_zone_id" {
  description = "Canonical hosted zone ID of the Application Load Balancer."
  value       = aws_lb.this.zone_id
}

output "security_group_id" {
  description = "ID of the ALB security group."
  value       = aws_security_group.this.id
}

output "target_group_arn" {
  description = "ARN of the HTTPS target group. Register application targets with this target group using the workload's deployment mechanism."
  value       = aws_lb_target_group.this.arn
}
