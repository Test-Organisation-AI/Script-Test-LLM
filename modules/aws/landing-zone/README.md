# AWS landing-zone foundation

This module creates AWS Organizations OUs for the configured environments and attaches a service control policy to each one. The policy denies actions outside the approved AWS regions and prevents an account in a governed OU from leaving the organization. OUs and the policy are tagged with the supplied tag map plus the `ClientIdentifier` and `Name` tags.

This is a focused governance component, not a complete landing zone or an AWS account-vending module. The caller must use the AWS provider configured for the management account or an appropriately delegated administrator, with Organizations SCPs enabled. The `region` input validates the caller's provider region; the Organizations resources themselves are global. The SCP is the enforcement mechanism for workload regions in accounts governed by the OUs.

## Usage

```hcl
module "landing_zone_foundation" {
  source = "path/to/this/module"

  region   = "eu-west-2"
  platform = "fin"

  tags = {
    Owner               = "cloud-platform"
    CostCentre          = "CC-1100"
    Environment         = "Development"
    Application         = "foundation"
    BusinessUnit        = "Finance"
    DataClassification  = "Internal"
    cost-center         = "CC-1100"
    owner               = "cloud-platform"
    environment         = "Development"
    business-platform   = "fin"
    data-classification = "Internal"
    service-class       = "Silver"
  }
}
```

## Inputs

| Name | Default | Description |
| --- | --- | --- |
| `region` | `eu-west-2` | Caller-configured AWS provider region; validated against the approved locations. |
| `approved_regions` | `eu-west-2`, `eu-west-1`, `eu-central-1` | Regions permitted by the attached SCP. |
| `platform` | `ent` | Approved business-platform slug used to produce account-name suggestions. |
| `environments` | Development, Staging / UAT, Production, Test, Disaster recovery | Environment OUs to create beneath the Organizations root. |
| `tags` | Required keys populated with safe placeholders | Tags applied to created OUs and the policy. Both organisation-mandated and client-required key spellings are required. Cost-center values are validated against the approved platform values. |

## Outputs

- `organization_id`: AWS Organizations ID.
- `environment_ou_ids`: environment-to-OU-ID map.
- `region_guardrail_policy_arn`: attached SCP ARN.
- `account_names_by_environment`: suggested `nwd-<platform>-<env>` account names. No accounts are created by this module.

## Client decisions and integrations

- Account placement decisions require one OU per environment, one account per business platform and environment, and shared non-production account placement for Development and Test. This module creates the environment OUs only; account vending, moving accounts into OUs, and the shared non-production account mapping must be handled by the organisation's account-vending workflow.
- Naming uses the client identifier `nwd` and the `nwd-<platform>-<env>[-<component>]` convention. The suggested account names are outputs; they are not account resources.
- The region input and SCP use the approved AWS locations `eu-west-2`, `eu-west-1` and `eu-central-1`, with London as the default. Personal-data workloads must remain in approved EU locations. The AWS provider is configured by the caller, not by this module.
- Required tag keys include the organisation's `Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, and `DataClassification`, along with the client-standard keys `cost-center`, `owner`, `environment`, `business-platform`, `data-classification`, and `service-class`. The two cost-center keys must contain an approved value from FIN-PLATFORMS.
- Configure Terraform state outside this module using the organisation's Azure Storage backend, with separate encrypted, locked, versioned state per environment. This module intentionally has no backend block.
- The existing `modules/aws/landing-zone` should remain the primary account-vending and landing-zone implementation. Use this module only where its OU and region-guardrail resources are not already provisioned; do not deploy duplicate OUs or SCPs. Integrate the existing AWS IAM, key-vault, backup, and monitoring modules for identity, customer-managed keys, backup, and monitoring. Configure federation, GuardDuty, Config, Security Hub, CloudTrail delivery to the immutable log archive, Sentinel forwarding, budgets, ServiceNow CMDB registration, and the hub-and-spoke network through the existing platform modules and organisation-level controls.
- This module does not configure workload encryption, logging destinations, backup retention, WAF, private endpoints, TLS endpoints, or role federation. Workloads and their platform modules must provide those controls as applicable; this module does not certify compliance.

## Rules and patterns

The module enforces the approved AWS locations through input validation and an OU-attached SCP, validates the client platform slug and cost-center tags, applies the required tag keys, and uses the client identifier and naming convention. It creates environment OUs for account/environment isolation. Approval workflows are operational process requirements and are not infrastructure resources.

The module follows the applicable parts of baseline patterns PAT-001 (Cloud Landing Zone), PAT-003 (Multi-Account / Subscription Segmentation), and PAT-037 (Policy-as-Code Guardrails). The broader identity, network, logging, backup, and compliance capabilities described by the landing-zone and other existing modules must be deployed and verified separately.

## Operational notes

The AWS Organizations root must already exist and the deployment identity must have permission to manage OUs and SCPs. Before applying, confirm SCPs are enabled, ensure all required AWS service operations and global-service calls are compatible with the region restriction, and confirm the target accounts are placed beneath the created OUs. Changes to the approved region list affect every account under these OUs. Use the client's approved pipeline and approval process for changes, and review the resulting policy with the Cloud Design Authority before production use.
