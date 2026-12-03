# AWS monitoring and logging module

Creates a CloudWatch Logs group encrypted with a module-managed customer-managed KMS key, retains hot logs for 90 days, and forwards matching log events (all events by default) to a preconfigured CloudWatch Logs subscription destination. The destination is an integration boundary: it must be authorized to receive the subscription and configured to forward to Microsoft Sentinel and the client's immutable archive pipeline. This module does not create the Sentinel connector, archive account or bucket, CloudTrail organisation trail, dashboards, or metric alarms.

## Requirements and provider configuration

Terraform `>=1.6`; AWS provider `~> 5.0`. The calling configuration must configure the AWS provider for the same region supplied to `region`; a module cannot set the caller's provider region. The region input is validated against `eu-west-1` and `eu-central-1`.

## Usage

```hcl
module "monitoring" {
  source = "./modules/monitoring"

  region                           = "eu-west-1"
  platform                         = "fin"
  environment                      = "Production"
  component                        = "payments"
  service_class                    = "Gold"
  data_classification              = "PCI (card data)"
  central_logging_destination_arn  = var.central_logging_destination_arn
  subscription_role_arn            = var.subscription_role_arn

  tags = {
    Owner              = "Payments"
    CostCentre         = "CC-1100"
    Environment        = "Production"
    Application        = "Payments"
    BusinessUnit       = "Finance"
    DataClassification = "PCI (card data)"
    cost-center        = "CC-1100"
    owner              = "Payments"
    environment        = "Production"
    business-platform  = "fin"
    data-classification = "PCI (card data)"
    service-class      = "Gold"
  }
}
```

Provide the ARN for a pre-existing subscription destination (such as an appropriately configured delivery pipeline). Do not put credentials or secrets in module inputs. Configure AWS authentication using the organisation's federated pipeline identity, and use the encrypted, locked, versioned per-environment state backend required by the client.

## Inputs

| Name | Required | Description |
|---|---:|---|
| `region` | Yes | AWS region for the caller-configured provider; restricted to `eu-west-1` or `eu-central-1`. |
| `platform` | Yes | Approved business platform code, used in the resource name. |
| `environment` | Yes | Approved environment, used in the resource name; Production cannot use Bronze. |
| `component` | No | Lowercase component suffix; defaults to `monitoring`. |
| `service_class` | Yes | Bronze, Silver, or Gold; recorded in tags. |
| `data_classification` | Yes | Approved classification recorded in tags. |
| `tags` | Yes | Must contain the six organisation-mandated keys and six client-mandated keys. Both cost-center tags are validated against approved FIN-PLATFORMS values. |
| `central_logging_destination_arn` | Yes | ARN of an existing authorized subscription destination, configured for Sentinel and archival forwarding. |
| `subscription_role_arn` | No | Role used for delivery where required by the destination. |

## Outputs

| Name | Description |
|---|---|
| `log_group_name` | CloudWatch Logs group name. |
| `log_group_arn` | CloudWatch Logs group ARN. |
| `kms_key_arn` | Customer-managed encryption key ARN. |
| `subscription_filter_name` | Central logging subscription filter name. |

## Client rules and implementation notes

- Uses `nwd-<platform>-<env>[-<component>]` naming and approved platform/environment values. AWS regions are restricted to the client's approved `eu-west-1` and `eu-central-1`; configure the caller's provider to the same region. EU residency is preserved by this region restriction.
- Creates a customer-managed KMS key with automatic rotation and encrypts the log group with that key. The log group and key have Terraform `prevent_destroy` safeguards.
- Enforces mandatory organisation and client tag keys, approved cost centers, and consistency between the service-class and data-classification inputs and their tag values.
- CloudWatch hot-log retention is 90 days. The external destination must implement the client's one-year archive and Sentinel delivery requirements. The module does not implement backup policies; service-class backup retention requirements belong to the separate backup solution.
- Client approval workflows (including cost, security, production-change, and pattern-deviation approvals) remain pipeline/governance responsibilities and are not infrastructure resources created here. Register deployments with ServiceNow and follow the client's federated identity, Terraform pipeline, and state requirements.

## Patterns and provider practices

Follows baseline pattern `PAT-042` for centralized logging and forwarding. The subscription destination and any downstream archive must be separately verified for tamper protection, access controls, Sentinel ingestion, and the one-year archive requirement. AWS security practices used here include customer-managed encryption, KMS rotation, bounded log retention, and protected log-group/key lifecycle. The 90-day retention and regional deployment constrain data exposure and avoid unbounded hot-log storage.