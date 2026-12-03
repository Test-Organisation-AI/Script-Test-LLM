# AWS Virtual Machine module

Creates one EC2 instance in an existing private subnet. It uses a caller-supplied hardened AMI, a customer-managed KMS key for the root EBS volume, required IMDSv2, termination protection, detailed monitoring, and required tags. The generated name follows `nwd-<platform>-<env>[-<component>]`.

## Important deployment blocker

The organisation configuration says its approved regions are `US`, while the client's AWS location decision approves only `eu-west-1` and `eu-central-1`. The client also requires personal data to remain in EU regions. These requirements have no common AWS region. The `region` input validation intentionally rejects every value until the client and organisation resolve the conflict. The caller must configure its AWS provider for the selected region; this module does not configure a provider.

## Inputs

| Name | Description |
|---|---|
| `region` | Caller provider region; currently blocked by the conflicting region requirements. |
| `business_platform` | Approved platform slug (`fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`). |
| `environment_slug` | Lowercase environment slug for the resource name. |
| `component` | Lowercase workload/component name for the resource name. |
| `golden_ami_id` | Approved hardened CIS image. The image pipeline must install the vulnerability and log agents and apply monthly patching, with critical patches within seven days. |
| `instance_type` | EC2 instance type approved for the workload and platform quota. |
| `subnet_id` | Existing private subnet ID. |
| `security_group_ids` | Existing least-privilege security group IDs. |
| `iam_instance_profile` | Existing least-privilege instance profile; use federated enterprise access and no long-lived credentials. |
| `kms_key_arn` | Existing customer-managed KMS key ARN. Key ownership and automatic annual rotation are managed by the client key service. |
| `root_volume_size_gib` | Root EBS volume size; defaults to 30 GiB. |
| `service_class` | `Bronze`, `Silver`, or `Gold`. Production is restricted to Silver or Gold. |
| `tags` | Map containing all required organisation and client keys. The two cost-centre keys must match an approved cost centre; business-platform, service-class, and classification tags are validated. |

## Outputs

`instance_id`, `private_ip`, `instance_arn`, `resource_name`, and `backup_retention_days` (the retention requirement to apply in the external AWS Backup policy).

## Usage

```hcl
module "vm" {
  source = "./modules/aws-vm"

  region             = "eu-west-1" # Will fail until the region decision conflict is resolved.
  business_platform  = "fin"
  environment_slug   = "dev"
  component          = "ledger"
  golden_ami_id      = var.approved_golden_ami_id
  instance_type      = "m6i.large"
  subnet_id          = var.private_subnet_id
  security_group_ids = [var.workload_security_group_id]
  iam_instance_profile = var.instance_profile_name
  kms_key_arn        = var.workload_kms_key_arn
  service_class      = "Silver"

  tags = {
    Owner              = "Platform Team"
    CostCentre         = "CC-1100"
    Environment        = "Development"
    Application        = "Ledger"
    BusinessUnit       = "Finance"
    DataClassification = "Internal"
    owner              = "Platform Team"
    cost-center        = "CC-1100"
    environment        = "Development"
    business-platform  = "fin"
    data-classification = "Internal"
    service-class      = "Silver"
  }
}
```

Inputs shown as `var.*` in the example must be supplied by the caller. No credentials or secrets belong in Terraform configuration; use the organisation's federated GitLab OIDC deployment identity and approved secrets services. Although the organisation intake names GitHub Actions, the client rules require GitLab Terraform pipelines and GitLab OIDC; reconcile that delivery-tool conflict before use.

## Boundaries and operations

This module deliberately consumes, rather than creates, network, IAM, KMS, and golden-image assets. No `existing_modules` were provided; integrate the approved landing-zone modules/services for those dependencies before deployment. The instance has no public IP. The caller supplies subnet and security groups that enforce hub-and-spoke routing, central egress, bastion/CyberArk administration, and enterprise WAF/private load-balancer ingress as applicable.

The instance resource does not configure AWS Backup, immutable cross-account copies, CloudTrail, CloudWatch log forwarding, Microsoft Sentinel, Rapid7, ServiceNow/CMDB registration, Systems Manager Patch Manager, account placement, IAM Identity Center, GuardDuty, or Security Hub. Those are landing-zone and image/pipeline responsibilities. Ensure the AWS Backup organisation policy consumes `service-class` and uses the exported retention period: Bronze 7 days, Silver 30 days, Gold 90 days. Bronze is not permitted in production. A single instance is not an HA design; the consuming architecture must meet its service-class availability and recovery objectives. Change and approval workflows, including cost, production, internet-facing, and pattern-deviation approvals, remain pipeline/governance responsibilities.

## Rules applied

The input validation, fixed EC2 settings, and documented integration contracts implement or surface the applicable client rules listed in the response `rules_applied` metadata. In particular, naming and mandatory tags are enforced in Terraform; the region conflict is fail-closed; private networking, customer-managed encryption, IMDSv2, service-class tagging, and production service-class constraints are enforced or required inputs. Controls that need account-wide services or operating processes are explicit integration prerequisites and are not falsely represented as resources created here.

## Patterns and provider guidance

This is an EC2 component aligned with the VM-based tiering approach in PAT-014, not a complete three-tier deployment. PAT-038 informs version-controlled, reviewed Terraform changes; secure state and pipeline controls must be implemented by the caller. The module follows AWS Well-Architected and AWS Security Reference Architecture guidance by using private placement, encryption, IMDSv2, termination protection, monitoring, explicit dependencies, and caller-managed least-privilege integrations.
