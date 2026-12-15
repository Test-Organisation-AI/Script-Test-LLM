# AWS monitoring module

Creates a CloudWatch log group for application logs, an `ERROR` metric filter and alarm, and an SNS topic for alarm actions when an existing topic ARN is not provided. Logs are KMS-encrypted and retained for 90 days. The module is a focused application-log component, not a replacement for ACME's existing fleet-wide monitoring module.

## Existing module and integration boundaries

`modules/aws/monitoring` already provides the organisation's monitoring capability. Prefer that module for fleet-wide monitoring and avoid deploying overlapping resources. This module's scoped log group and alarm can be used only where a workload needs a dedicated application log sink. Configure CloudTrail organisation trails, immutable archive storage, central Sentinel forwarding, AWS Backup, GuardDuty, AWS Config/Security Hub, Rapid7, and ServiceNow registration through the existing platform modules and account-level services. This module does not establish those integrations or provision a cross-cloud Sentinel destination.

The workload must publish logs to the resulting log group and sanitize sensitive data before logging. When the default SNS topic is created, configure subscriptions and delivery permissions using the approved notification workflow; the topic has no subscribers by default.

## Naming, regions, tags, and security

Names follow `nwd-<platform>-<env>[-<component>]`, using `client_id`, `platform`, `environment_code`, and `component`. The default AWS region is `eu-west-2`; `region` is restricted to `eu-west-2`, `eu-west-1` and `eu-central-1` and checked against the region configured on the caller's AWS provider. This implements the AWS location mapping for the organisation's EU residency requirement. Set the provider region consistently; this module intentionally contains no provider block.

The `tags` map must include the organisation keys `Owner`, `CostCentre`, `Environment`, `Application`, `BusinessUnit`, and `DataClassification`, plus the client-required keys `owner`, `cost-center`, `environment`, `business-platform`, `data-classification`, and `service-class`. `CostCentre` and `cost-center` are validated against approved FIN-PLATFORMS cost centers. Defaults include placeholders so the module can plan without inputs; replace `unassigned` values and ensure all values accurately describe the workload before production. The module adds a `Name` tag.

A rotating customer-managed KMS key is created by default, and CloudWatch log group retention is fixed at 90 days to meet the hot-log retention standard. Both the key and log group have Terraform `prevent_destroy` protection. Provide `kms_key_arn` to use an existing customer-managed key; key lifecycle and rotation then remain the caller's responsibility. The default SNS topic uses the log encryption key for server-side encryption. Provide `alarm_topic_arn` to use an existing notification topic.

The alarm detects log events matching the literal `ERROR` pattern over a five-minute period. It is a basic application signal and should be supplemented with workload-specific metrics, dashboards, alert routing, and on-call runbooks. Ensure publishers and operators use TLS 1.2 or higher and least-privilege IAM permissions. Do not put secrets or sensitive personal/card data in logs.

## Inputs

| Name | Default | Description |
|---|---|---|
| `client_id` | `nwd` | Approved client identifier; validated. |
| `region` | `eu-west-2` | Approved AWS region; must match the configured provider region. |
| `platform` | `ent` | Business platform code; validated against approved platform codes. |
| `environment_code` | `dev` | Environment name component: `dev`, `stg`, `prod`, `test`, or `dr`. |
| `environment` | `Development` | Environment tag value. |
| `component` | `monitoring` | Lowercase resource-name component. |
| `service_class` | `Silver` | `Bronze`, `Silver`, or `Gold`; Production must be Silver or Gold. |
| `kms_key_arn` | `null` | Existing customer-managed key ARN; null creates a rotating key. |
| `alarm_topic_arn` | `null` | Existing SNS topic ARN; null creates an encrypted topic. |
| `tags` | Required-key map with placeholders | Resource tags. Mandatory keys and approved cost-center values are validated. Update the `service-class` and `business-platform` values consistently with their corresponding inputs. |

## Outputs

`log_group_name` and `log_group_arn` identify the CloudWatch log group. `kms_key_arn` identifies its encryption key. `error_alarm_arn` identifies the alarm, and `alarm_topic_arn` identifies the topic used for alarm actions.

## Rules and patterns applied

- `CLI-001`, `LZ-ORG-04`: fixed client ID and local name construction follow the approved naming scheme.
- `LOC-AWS`, `CLI-003`, `CLI-021`, `CTL-DAT-001`: region input and provider-region check restrict this deployment to approved EU regions.
- `CLI-012`, `LZ-KEY-01`, `LZ-KEY-02`, `CTL-ENC-001`: default customer-managed KMS key has automatic yearly rotation; an externally supplied key must be customer-managed and maintained by its owner.
- `CLI-018`, `LZ-FIN-02`, `FIN-PLATFORMS`, `CTL-FIN-001`: required tags are validated and both cost-center spellings are constrained to approved values.
- `LZ-LOG-03`: CloudWatch log retention is set to 90 days. Immutable one-year archive and organisation-wide audit trail are platform-level integrations, not created here.
- `CLI-014`, `LZ-LOG-01`, `LZ-LOG-02`, `CTL-LOG-001`: this module provides a local log sink and alarm only. Central CloudTrail, immutable archive, and Sentinel integration must be supplied by the existing monitoring/landing-zone platform.
- `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, `POL-SLA-01`: validates service class and disallows Bronze for Production. Log retention remains the separate 90-day logging requirement; backup retention is owned by the backup module. Zone redundancy is not configured by this regional CloudWatch log group.
- `CLI-022`, `CLI-023`: Terraform module use and encrypted, locked, versioned per-environment state are stack/backend pipeline requirements; this module does not configure a backend.
- `CLI-016`, `LZ-OPS-01`, `CTL-OPS-001`, `CLI-024`, `CLI-025`, `APR-01`, `APR-02`, `APR-03`, `APR-04`, `APR-05`, `APR-06`: ServiceNow registration, support ownership, design approval, and approval workflows are documented operational requirements and are not infrastructure created by this module.

Baseline pattern `PAT-042` is applied in a scoped form through CloudWatch log collection and an alert. Use the existing monitoring module to complete unified central logging, dashboards, and on-call integration. `PAT-043` tagging is supported, but budgets and cost alerts are not provisioned here.

## Usage

```hcl
module "application_monitoring" {
  source = "modules/aws/monitoring"

  region           = "eu-west-2"
  platform         = "fin"
  environment      = "Production"
  environment_code = "prod"
  component        = "payments"
  service_class    = "Gold"

  tags = {
    Owner               = "payments-team"
    CostCentre          = "CC-1100"
    Environment         = "Production"
    Application          = "payments"
    BusinessUnit         = "Finance"
    DataClassification   = "Confidential"
    owner                = "payments-team"
    cost-center          = "CC-1100"
    environment          = "Production"
    business-platform    = "fin"
    data-classification  = "Confidential"
    service-class        = "Gold"
  }
}
```

The caller configures the AWS provider and Terraform backend. Use the organisation's GitLab module registry and pipeline controls for deployment; production changes require the applicable approval workflow. This example assumes the caller's provider is configured for the same approved region.
