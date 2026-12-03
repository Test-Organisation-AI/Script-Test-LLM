output "organization_id" {
  description = "AWS Organizations ID created for this landing-zone foundation."
  value       = aws_organizations_organization.this.id
}

output "organization_root_id" {
  description = "Root ID of the AWS Organization."
  value       = aws_organizations_organization.this.roots[0].id
}

output "environment_organizational_unit_ids" {
  description = "Map of environment slug to its Organizations OU ID."
  value       = { for environment, ou in aws_organizations_organizational_unit.environment : environment => ou.id }
}

output "member_account_ids" {
  description = "Map of input account key to created AWS account ID."
  value       = { for key, account in aws_organizations_account.this : key => account.id }
}

output "member_account_names" {
  description = "Map of input account key to the generated nwd-platform-environment account name."
  value       = local.account_names
}

output "organization_trail_arn" {
  description = "ARN of the multi-Region organization CloudTrail trail."
  value       = aws_cloudtrail.organization.arn
}
