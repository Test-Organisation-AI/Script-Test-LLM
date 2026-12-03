output "organization_id" {
  description = "AWS Organizations ID."
  value       = aws_organizations_organization.this.id
}

output "workloads_ou_id" {
  description = "ID of the Workloads organizational unit."
  value       = aws_organizations_organizational_unit.workloads.id
}

output "environment_ou_ids" {
  description = "Environment organizational unit IDs."
  value       = { for environment, ou in aws_organizations_organizational_unit.environment : environment => ou.id }
}

output "account_ids" {
  description = "IDs of accounts created by this module, keyed by the caller's accounts map keys."
  value       = { for key, account in aws_organizations_account.this : key => account.id }
}

output "cloudtrail_arn" {
  description = "ARN of the organization-wide CloudTrail trail."
  value       = aws_cloudtrail.organization.arn
}

output "guardrail_policy_id" {
  description = "ID of the region and audit-protection SCP attached to each environment OU."
  value       = aws_organizations_policy.workload_guardrails.id
}
