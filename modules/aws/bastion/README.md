# AWS Bastion module

Creates a single private EC2 bastion in an existing VPC and private subnet. SSH ingress is limited to explicitly supplied source security groups; public IP assignment is disabled, HTTPS egress is restricted to supplied CIDRs, IMDSv2 is required, and the root volume and CloudWatch log group use an existing customer-managed KMS key. The instance has API termination protection enabled.

## Prerequisites and boundaries

- Configure the AWS provider in the caller for `region`; the module validates the region input and checks that it matches the provider's current region. Approved locations are `eu-west-1` (Ireland) and `eu-central-1` (Frankfurt), consistent with the organisation residency setting and `LOC-AWS`.
- Deploy into an existing private subnet and governed VPC. The network, Transit Gateway, central firewall, IAM Identity Center, federated workforce identity, CyberArk/PIM workflows, and account/OU structure are outside this module. Use the existing landing-zone and network modules rather than recreating those resources here.
- Supply an approved hardened, CIS-benchmarked golden AMI. Confirm it includes the required vulnerability and logging agents, patching configuration, and CloudWatch agent configuration that sends audit/security logs to approved central destinations, including Microsoft Sentinel through the organisation's integration.
- Supply an existing least-privilege EC2 instance profile and customer-managed KMS key. The role must provide required Systems Manager access and agent log delivery; the KMS key policy must permit the required EBS and CloudWatch Logs operations. Key ownership, annual rotation, monitoring, and access auditing are managed by the client key-management foundation.
- AWS Backup is not created by this module. The `backup-retention-days` tag is set to 7, 30, or 90 according to service class; the account-level AWS Backup policy must use that class and create the required separate-account immutable copy and restore tests.
- This is one EC2 instance in one subnet/AZ, not a highly available or zone-redundant bastion service. Gold/Silver service-class backup and support obligations still apply; use a separately engineered multi-AZ access solution if the availability target requires it.
- Configure Terraform state in the caller's Azure Storage backend per environment, with encryption, locking, and versioning; keep deployment through the approved Terraform pipeline. Backend configuration is intentionally not included in this module.

## Naming and tags

The EC2 Name tag and security-group name follow `nwd-<platform>-<env>-bastion`. `platform` must be an approved platform code and `environment` must be `dev`, `test`, `stg`, `prod`, or `dr`. Deploy separate environments in their governed accounts. The `tags` input must contain the organisation-required keys (`Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, `DataClassification`) and client-required keys (`owner`, `cost-center`, `environment`, `business-platform`, `data-classification`, `service-class`). Both cost-centre tags must match the selected platform's approved FIN-PLATFORMS value. The module adds `ClientIdentifier=nwd` and the service-class-derived `backup-retention-days` tag.

## Inputs

| Name | Description |
|---|---|
| `region` | Approved AWS region; must match the caller's AWS provider region. |
| `platform` | Business platform identifier: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | Environment code: `dev`, `test`, `stg`, `prod`, or `dr`. Production requires Silver or Gold. |
| `ami_id` | Approved hardened golden AMI ID. |
| `instance_type` | EC2 instance type selected for the service and quota. |
| `subnet_id`, `vpc_id` | Existing private subnet and VPC identifiers. |
| `source_security_group_ids` | Non-empty list of security groups allowed to SSH to the instance. |
| `egress_cidr_blocks` | Approved destinations for TCP/443 egress; unrestricted IPv4/IPv6 destinations are rejected. |
| `instance_profile_name` | Existing instance profile for Systems Manager and required agents. |
| `kms_key_arn` | Existing regional customer-managed KMS key ARN. |
| `service_class` | `Bronze`, `Silver`, or `Gold`; determines the retention tag (7, 30, or 90 days). |
| `tags` | Tag map containing the mandatory organisation and client keys and valid values. |

## Outputs

- `instance_id`, `instance_arn`, `private_ip`
- `security_group_id`
- `log_group_arn`

## Usage

```hcl
module "bastion" {
  source = "<private-module-registry>/bastion/aws"

  region                = "eu-west-1"
  platform              = "fin"
  environment           = "prod"
  ami_id                = var.approved_bastion_ami_id
  instance_type         = "t3.small"
  subnet_id             = var.private_subnet_id
  vpc_id                = var.vpc_id
  source_security_group_ids = [var.admin_access_security_group_id]
  egress_cidr_blocks    = var.approved_egress_cidrs
  instance_profile_name = var.bastion_instance_profile_name
  kms_key_arn           = var.customer_managed_kms_key_arn
  service_class         = "Silver"

  tags = {
    Owner             = "Cloud Platform Operations"
    CostCentre        = "CC-1100"
    Environment       = "Production"
    Application       = "SecureAdminAccess"
    BusinessUnit      = "Finance"
    DataClassification = "Internal"
    owner              = "Cloud Platform Operations"
    cost-center        = "CC-1100"
    environment        = "Production"
    business-platform  = "fin"
    data-classification = "Internal"
    service-class      = "Silver"
  }
}
```

## Applied client rules

The module validates approved AWS locations, mandatory tags and cost centres, service class, production class eligibility, and provider-region consistency. It enforces private-only access, IMDSv2, customer-managed encryption, and termination protection. Identity federation, CyberArk/PIM, Sentinel forwarding, vulnerability tooling, CMDB registration, backups and restores, patching, organisation account controls, state management, pipeline approvals, and design authority require the client's existing platform services or operational processes; this module documents those integration requirements but does not create them. Approval workflow rules are documented-only and remain external to infrastructure.

## Patterns and provider guidance

The module follows baseline patterns PAT-001 (Cloud Landing Zone), PAT-002 (Hub-and-Spoke Network), PAT-003 (Multi-Account / Subscription Segmentation), PAT-004 (Identity Federation and SSO), PAT-005 (Hybrid Connectivity), PAT-032 (Zero Trust Access), PAT-034 (Secrets and Key Management), PAT-037 (Policy-as-Code Guardrails), and PAT-045 (Compliance-Ready Cloud Landing Zone). AWS Well-Architected practices include private network placement, least-privilege security-group rules, IMDSv2, customer-managed encryption, detailed monitoring, and centralized log integration. These controls support the relevant CIS, ISO 27001, GDPR, PCI-DSS, and HIPAA obligations; the module does not certify compliance.
