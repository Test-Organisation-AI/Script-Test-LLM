# Regulated VM workload

This root-style Terraform stack composes the existing IAM, key-vault, VM, monitoring, and backup components. It defaults to an EU-region, small EC2 instance with encrypted gp3 storage, termination protection, a daily AWS Backup schedule, and Silver service class. The VM module creates its own Systems Manager-capable instance profile unless an existing profile is supplied.

## Component connections

```text
key-vault KMS key ARN ──> VM EBS encryption
                      └─> monitoring encryption
IAM role ──> exposed as a stack output (not connected to the VM profile)
VM, monitoring, and backup components ──> shared workload tags
```

The component interfaces supplied for this stack do not include an instance-ID input for monitoring or backup, a KMS-key input for backup, or an instance-profile output from IAM. Consequently, this stack cannot explicitly connect the VM to an instance-specific alarm or backup selection, or attach the IAM component's role as the VM profile. Review these interface limitations before relying on instance-level monitoring or backup coverage.

## Inputs

All inputs have defaults, so Terraform can be run without setting any input values. Important inputs include `region` (`eu-west-2`), `environment` (`development`), `business_platform` (`ent`), `service_class` (`Silver`), `instance_type` (`t3.small`), optional `ami_id`, `vpc_id`, and `subnet_id`, the backup schedule, and the shared `tags` map. Optional resource identifiers default to `null`; IAM trust principals and policy statements default to empty lists. Replace placeholder tag values and configure approved IAM trust before production use. The caller must configure the AWS provider for the same region as `var.region`.

## Outputs

Outputs include IAM role identifiers and ARN, KMS key and secret identifiers, EC2 instance ID/ARN/private IP/security group/profile, monitoring alarm/topic/log-group identifiers, and backup plan/vault/role/retention details.
