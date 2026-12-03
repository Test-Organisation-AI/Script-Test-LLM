# AWS IAM role and policy module

Creates one AWS IAM role, one customer-managed permissions policy, and their attachment. The role requires an explicit trust policy and an existing permissions boundary; the module creates no IAM users or access keys. It applies the `nwd-<platform>-<env>[-<component>]` naming convention and validates region context, service class, cost centre, and mandatory tags.

## Usage

The trust and permissions documents below are illustrative templates only. Supply approved principals, conditions, actions, and resource ARNs for the workload; do not use broad trust or permissions in production. `ci_oidc_provider_arn` and `target_resource_arn` are caller-owned values, not module inputs.

```hcl
module "workload_role" {
  source = "<private-module-registry-path>"

  platform        = "fin"
  environment     = "Production"
  component       = "payments"
  deployment_region = "eu-west-1"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = var.ci_oidc_provider_arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = { StringEquals = { "<approved-provider-claim>" = "<approved-subject>" } }
    }]
  })

  policy_document = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["<required-service>:<required-action>"]
      Resource = var.target_resource_arn
    }]
  })

  permissions_boundary_arn = var.permissions_boundary_arn
  tags = {
    Owner               = "Payments Platform"
    CostCentre          = "CC-1100"
    Environment         = "Production"
    Application         = "Payments"
    BusinessUnit        = "Finance"
    DataClassification  = "Confidential"
    cost-center         = "CC-1100"
    owner               = "Payments Platform"
    environment         = "production"
    business-platform   = "fin"
    data-classification = "Confidential"
    service-class       = "Silver"
  }
}
```

## Inputs

| Name | Required | Description |
|---|---:|---|
| `platform` | Yes | Platform identifier: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. Determines the role path and expected cost centre. |
| `environment` | Yes | One of `Development`, `Staging / UAT`, `Production`, `Test`, or `Disaster recovery`; must match the `Environment` tag. |
| `component` | No | Optional lowercase hyphen-separated name component. Defaults to an empty string. |
| `deployment_region` | No | Governance region context, default `eu-west-1`. IAM is global; this does not configure the AWS provider. |
| `assume_role_policy` | Yes | JSON trust policy. Use narrowly scoped federation principals and conditions. |
| `policy_document` | Yes | JSON least-privilege permissions policy. |
| `permissions_boundary_arn` | Yes | ARN of an existing customer-managed IAM permissions boundary. |
| `policy_description` | No | Policy description; defaults to a Terraform-managed description. |
| `max_session_duration_seconds` | No | Role session limit, 3600–43200 seconds; defaults to 3600. |
| `tags` | Yes | Tag map. Requires organisation keys (`Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, `DataClassification`) and client keys (`cost-center`, `owner`, `environment`, `business-platform`, `data-classification`, `service-class`). Values are validated for platform, environment, cost centre, classification, and service class. |

## Outputs

| Name | Description |
|---|---|
| `role_name` | Created IAM role name. |
| `role_arn` | Created IAM role ARN. |
| `policy_arn` | Created customer-managed policy ARN. |

## Rules and patterns applied

- Region context is restricted to `eu-west-1` and `eu-central-1`. The IAM service itself is global; the region input is a governance check and does not select the provider region.
- Mandatory organisation and client tags are required. The cost centre must match the selected business platform, and production roles must use Silver or Gold service class. Bronze is not permitted for production.
- The role uses a required permissions boundary and caller-provided trust and permissions policies. The module does not create users, access keys, federation providers, logging infrastructure, or approval workflows.
- Followed baseline patterns: `PAT-004` (federated identity and role access), `PAT-032` (least-privilege access), and `PAT-037` (policy guardrails). These are implemented only to the extent of this IAM role module; organisation-wide controls remain external.
- Use the existing landing zone for IAM Identity Center, Entra ID federation, pipeline OIDC providers, CloudTrail organisation trails, Sentinel integration, SCPs, and account separation. No existing modules were supplied in the request; pass existing boundary and federation resources by ARN rather than creating duplicates here.

## Operational requirements

Configure the AWS provider and backend in the calling root module. The client requires encrypted, locked, versioned per-environment Terraform state; this module does not configure a backend. Ensure role assumption and IAM changes are captured by the organisation's CloudTrail trail and forwarded to Microsoft Sentinel. Complete applicable ServiceNow registration and the organisation's approval workflow outside this module. Review trust and permissions documents for least privilege before applying.
