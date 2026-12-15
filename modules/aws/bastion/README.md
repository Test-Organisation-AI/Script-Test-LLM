# AWS Bastion / Secure Admin Access

Creates a private EC2 administration host managed through Systems Manager Session Manager. The host has no public IP, no security-group ingress, HTTPS-only egress, IMDSv2 enforcement, detailed monitoring, an encrypted gp3 root volume, and a customer-managed KMS key. It creates a Session Manager document and encrypted CloudWatch log group for session logs. The document must be explicitly selected by the session caller; this module does not change account-wide Session Manager preferences or grant workforce access.

## Use and existing modules

The organisation already lists `modules/aws/bastion`. Review and reuse that module rather than maintaining a duplicate implementation; this module specification is provided as an integration/reference design. Use the existing `modules/aws/iam`, `modules/aws/key-vault`, `modules/aws/landing-zone`, `modules/aws/monitoring`, and `modules/aws/backup` for their respective responsibilities where their interfaces support the workload. The bastion module accepts a VPC, private subnet IDs, instance profile name, and KMS key ARN so those shared resources can be supplied by the landing zone, IAM, and key-vault modules. Backup policy and backup-vault resources belong to the existing backup module/landing-zone policy, not this ephemeral host.

## Requirements and caller configuration

- The caller configures the AWS provider; configure it for the same `region` input. The module itself does not configure a provider.
- Use the approved landing-zone spoke VPC and private subnets. In a production estate, do not rely on the default VPC fallback.
- The default subnet lookup finds subnets tagged `Tier=Private` in the selected VPC. If `vpc_id` is null, the default VPC is looked up. If `subnet_ids` is null and no matching private subnet exists, planning/apply fails its precondition.
- If `instance_profile_name` is null, the module creates an EC2 role/profile with `AmazonSSMManagedInstanceCore`; otherwise it uses the supplied profile. The caller must ensure the supplied profile enables Systems Manager access.
- If `kms_key_arn` is null, a rotating customer-managed KMS key and alias are created. Otherwise the supplied key is used for the root volume and session log group. Coordinate key permissions with the key-owning module/account.
- The AMI is looked up from the AWS public SSM parameter for the latest Amazon Linux 2023 x86_64 image in the provider's configured region. This is not a client golden image; confirm the approved image and Rapid7/log-agent installation approach before production use.
- `tags` defaults include all mandatory keys with placeholders. Replace placeholders in the workload stack. The map requires both ACME organisation keys (`Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, `DataClassification`) and the client-standard keys (`owner`, `cost-center`, `environment`, `business-platform`, `data-classification`, `service-class`). `cost-center` is limited to approved FIN-PLATFORMS values.
- Resource names follow `nwd-<platform>-<env>-<component>`. The default client ID is fixed to `nwd`; platform and environment inputs are validated.

## Residency and service class

`region` is restricted to `eu-west-2` (London), `eu-west-1` (Ireland) and `eu-central-1` (Frankfurt), matching ACME Bank's approved AWS locations and its data-residency requirement. Terraform does not select a region through this input: the caller must configure the AWS provider for the same approved region. The host is placed in the VPC/subnet selected by the caller or private-subnet fallback.

Service class defaults to Silver. Production is limited to Silver or Gold. `backup_retention_days` outputs 7, 30, or 90 days for Bronze, Silver, or Gold respectively, for use by the existing AWS Backup policy/module. This host is treated as rebuildable and this module does not attach a backup plan. Silver/Gold API termination protection is enabled; this can require an explicit protection change before planned destruction. The deployment is a single EC2 instance in one subnet, not a multi-AZ fleet; it does not satisfy a zone-redundancy requirement by itself.

## Security, logging, and operations

- Administrative access is through Systems Manager, not inbound SSH/RDP. The security group has no ingress rules. IAM Identity Center federated with Entra ID, CyberArk/Entra PIM approval, least-privilege session permissions, and alerting on privileged access are landing-zone and identity-module responsibilities.
- Security-group egress allows TCP 443 to `0.0.0.0/0` to support Systems Manager and AWS APIs. Route traffic through the approved hub firewall and use private Systems Manager VPC endpoints where available; adjust egress to approved endpoint destinations when the network design permits.
- Session logs use a KMS-encrypted CloudWatch log group with 90-day retention. Sessions must use the output `session_document_name` for this document's logging settings. Configure forwarding to Microsoft Sentinel and the one-year archive through the existing monitoring/log-archive platform. This module does not create or configure that integration.
- The module does not install Rapid7 or a separate log agent, register a ServiceNow CI, create AWS Backup resources, manage patch schedules, or configure account-wide CloudTrail/GuardDuty/Config/Security Hub. Integrate those through the landing zone, monitoring, backup, and operations processes before production.
- Terraform state encryption, locking, versioning, per-environment separation, GitLab/private registry pipeline controls, OIDC deployment roles, approvals, and drift checks are workload-pipeline/backend responsibilities, not resources in this module.

## Inputs

| Name | Default | Description |
|---|---|---|
| `client_id` | `nwd` | Client naming identifier; validated as fixed by the standard. |
| `platform` | `ops` | Approved business-platform identifier. |
| `environment` | `development` | Environment name; production requires Silver or Gold. |
| `component` | `bastion` | Name component appended to the resource name. |
| `region` | `eu-west-2` | Approved AWS region; caller provider must match. |
| `vpc_id` | `null` | VPC ID; null looks up the default VPC. |
| `subnet_ids` | `null` | Private subnets; null discovers `Tier=Private` subnets. |
| `instance_profile_name` | `null` | Existing profile; null creates an SSM-enabled profile. |
| `kms_key_arn` | `null` | Existing customer-managed key; null creates one with rotation enabled. |
| `instance_type` | `t3.micro` | Administration instance size. |
| `root_volume_size_gib` | `20` | Encrypted gp3 root volume size. |
| `service_class` | `Silver` | Bronze, Silver, or Gold; Bronze is not allowed in production. |
| `data_classification` | `Internal` | ACME-supported data classification. |
| `tags` | Placeholder map | Required organisational and client-standard tags; replace placeholders. |

## Outputs

`instance_id`, `private_ip`, `security_group_id`, `kms_key_arn`, `session_log_group_name`, `session_document_name`, and `backup_retention_days`.

## Rules and patterns applied

The implementation enforces approved AWS regions, production service-class constraints, required tags and approved cost centers, private access, CMK encryption, IMDSv2, and 90-day hot log retention. Identity federation, privileged access, SIEM forwarding, immutable audit archives, backup policy, vulnerability tooling, CMDB registration, approvals, and account/network guardrails are integration or operational requirements; see the rules and warnings supplied with this module. The module follows the Cloud Landing Zone, Hub-and-Spoke Network, Multi-Account Segmentation, Identity Federation and SSO, Hybrid Connectivity, Zero Trust Access, Secrets and Key Management, Private Endpoints, Policy-as-Code Guardrails, and Compliance-Ready Cloud Landing Zone baseline patterns (PAT-001, PAT-002, PAT-003, PAT-004, PAT-005, PAT-032, PAT-034, PAT-035, PAT-037, PAT-045).

## Example

```hcl
module "bastion" {
  source = "./modules/aws/bastion-reference"

  region                 = "eu-west-2"
  platform               = "fin"
  environment            = "production"
  vpc_id                 = var.spoke_vpc_id
  subnet_ids             = var.private_subnet_ids
  instance_profile_name  = var.bastion_instance_profile_name
  kms_key_arn            = var.security_kms_key_arn
  service_class          = "Gold"
  data_classification    = "Internal"

  tags = {
    Owner               = "platform-team"
    CostCentre          = "CC-1100"
    Environment         = "production"
    Application         = "secure-admin"
    BusinessUnit        = "Finance"
    DataClassification  = "Internal"
    owner               = "platform-team"
    cost-center         = "CC-1100"
    environment         = "production"
    business-platform   = "fin"
    data-classification = "Internal"
    service-class       = "Gold"
  }
}
```

The source path above is illustrative; use the reviewed repository module path and the caller's approved remote state/module registry conventions.
