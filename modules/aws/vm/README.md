# AWS VM module

Creates a single EC2 instance with an encrypted gp3 root volume, customer-managed KMS key by default, IMDSv2 required, no public IP, no security-group ingress rules, detailed monitoring, and an instance profile with Systems Manager core permissions. The AWS provider is configured by the caller, and must use the same region supplied to this module.

## Naming and location

The generated name follows `nwd-<platform>-<env>[-<component>]` using the approved platform short code, environment and component inputs. The default region is `eu-west-2`; only `eu-west-2`, `eu-west-1` and `eu-central-1` are accepted. Set the caller's AWS provider region to the same value. This enforces the organisation's EU location decision for AWS; it does not place or manage the AWS account in a landing-zone OU.

## Inputs

| Input | Default | Purpose |
|---|---|---|
| `region` | `eu-west-2` | Approved AWS region; must match the caller-configured provider. |
| `business_platform` | `ent` | Approved platform code used for naming. |
| `environment` | `development` | Environment; production permits only Silver or Gold service class. |
| `component` | `vm` | Name suffix. |
| `service_class` | `Silver` | Bronze/Silver/Gold; output `backup_retention_days` is 7/30/90 respectively. |
| `instance_type` | `t3.small` | EC2 size. |
| `ami_id` | `null` | Approved hardened golden image. Null falls back to the regional Amazon Linux 2023 public SSM image; use an approved golden AMI in production. |
| `vpc_id` | `null` | Null uses the default VPC. |
| `subnet_id` | `null` | Null uses the first subnet in the selected VPC. If supplied, also supply `vpc_id`. |
| `kms_key_arn` | `null` | Null creates a customer-managed, automatically rotating KMS key. |
| `instance_profile_name` | `null` | Null creates a profile with Systems Manager core access. Add workload permissions through the approved IAM module. |
| `root_volume_size` | `30` | Encrypted gp3 root volume size in GiB. |
| `deletion_protection` | `true` | EC2 API termination protection. |
| `user_data` | `null` | Optional non-secret bootstrap script. |
| `tags` | Required keys with placeholder values | Tags applied to module resources; mandatory keys are validated. Replace placeholders with workload values. |

Every AWS-tagged resource receives organisation tags (`Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, `DataClassification`) and client-standard tags (`cost-center`, `owner`, `environment`, `business-platform`, `data-classification`, `service-class`). The cost-centre values are restricted to the approved FIN-PLATFORMS list.

## Outputs

`instance_id`, `private_ip`, `instance_arn`, `security_group_id`, `kms_key_arn`, `instance_profile_name`, `backup_retention_days`, and `resource_name` are available to the workload stack.

## Rules and controls applied

- AWS location is restricted to `eu-west-2` / `eu-west-1` / `eu-central-1`; provider-region mismatch fails a precondition.
- Client-required tags and approved cost-centre values are validated. VM defaults to private addressing, no inbound security-group rules, and IMDSv2.
- EBS is encrypted with a customer-managed key by default; the module enables automatic KMS key rotation. The EBS volume is deleted with the VM.
- Production cannot select Bronze. Backup retention is surfaced for the existing backup module: Bronze 7 days, Silver 30 days, Gold 90 days.
- The VM gets Systems Manager core permissions by default; no static credentials are created or embedded.
- Client requirements for hardened/CIS images, Rapid7 and log-agent installation, Sentinel forwarding, patch scheduling, ServiceNow registration, cross-account immutable backups, and central network routing require the associated approved image, landing-zone services, pipeline, and existing modules. This VM module does not claim to configure those integrations.
- Use the existing `modules/aws/key-vault`, `modules/aws/iam`, `modules/aws/bastion`, `modules/aws/backup`, `modules/aws/monitoring`, and `modules/aws/landing-zone` modules for their respective shared services rather than duplicating those platform capabilities here.

## Usage

```hcl
module "vm" {
  source = "../../modules/aws/vm"

  region           = "eu-west-2"
  business_platform = "fin"
  environment      = "development"
  component        = "ledger-worker"
  service_class    = "Silver"
  ami_id           = var.approved_hardened_ami_id
  vpc_id           = var.workload_vpc_id
  subnet_id        = var.private_subnet_id
  kms_key_arn      = var.workload_kms_key_arn

  tags = {
    Owner                 = "platform-team"
    CostCentre            = "CC-1100"
    Environment           = "development"
    Application           = "ledger"
    BusinessUnit          = "Finance"
    DataClassification    = "Confidential"
    cost-center           = "CC-1100"
    owner                 = "platform-team"
    environment           = "development"
    business-platform     = "fin"
    data-classification   = "Confidential"
    service-class         = "Silver"
  }
}
```

Do not place secret values in Terraform source, tags, or user data. Run through the approved Terraform pipeline and ensure the caller's encrypted, locked, versioned state backend meets the organisation's state standard.
