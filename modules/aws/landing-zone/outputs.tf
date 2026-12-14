output "organization_id" {
  description = "AWS Organizations ID containing the created environment OUs."
  value       = data.aws_organizations_organization.current.id
}

output "environment_ou_ids" {
  description = "Map of environment names to created OU IDs."
  value       = { for environment, ou in aws_organizations_organizational_unit.environment : environment => ou.id }
}

output "region_guardrail_policy_arn" {
  description = "ARN of the service control policy attached to each environment OU."
  value       = aws_organizations_policy.region_guardrail.arn
}

output "account_names_by_environment" {
  description = "Suggested account names following nwd-<platform>-<env>; account vending is not performed by this module."
  value       = local.account_names
}
