# AWS load balancer

Creates an AWS Application Load Balancer, an associated security group, and an HTTPS target group. The load balancer is internal by default, accepts no inbound traffic until approved sources are supplied, uses HTTPS for targets, and enables deletion protection for Silver and Gold service classes. The module expects the caller to configure the AWS provider; its `region` input is validated against the provider's configured region.

## Usage

```hcl
module "application_load_balancer" {
  source = "<private-module-registry>/aws/load-balancer"

  region       = "eu-west-2"
  platform     = "fin"
  environment  = "production"
  component    = "payments"
  service_class = "Gold"

  vpc_id     = var.workload_vpc_id
  subnet_ids = var.private_subnet_ids

  certificate_arn            = var.acm_certificate_arn
  ingress_security_group_ids = [var.application_client_security_group_id]
  log_bucket_name            = var.central_load_balancer_log_bucket

  tags = {
    Owner               = "payments-team"
    CostCentre          = "CC-1100"
    Environment         = "production"
    Application         = "payments"
    BusinessUnit        = "Finance"
    DataClassification  = "Confidential"
    "cost-center"       = "CC-1100"
    owner               = "payments-team"
    environment         = "production"
    "business-platform" = "fin"
    "data-classification" = "Confidential"
    "service-class"     = "Gold"
  }
}
```

## Inputs

| Name | Default | Description |
| --- | --- | --- |
| `region` | `eu-west-2` | Must be `eu-west-2`, `eu-west-1` or `eu-central-1` and match the configured AWS provider. |
| `platform` | `ent` | Approved platform short name used in resource naming. |
| `environment` | `development` | `production`, `staging`, `development`, `test`, or `dr`. |
| `component` | `lb` | Name component appended to `nwd-<platform>-<environment>-<component>`. |
| `service_class` | `Silver` | Bronze, Silver, or Gold. Production permits Silver or Gold only. Silver and Gold enable deletion protection. |
| `internal` | `true` | Set false only with the enterprise WAF web ACL configured. |
| `vpc_id` | `null` | Null discovers the account's default VPC. Prefer supplying the workload VPC from the landing-zone/network module. |
| `subnet_ids` | `null` | Null discovers all subnets in the selected VPC. Supply at least two suitable subnets across Availability Zones; for internal load balancers, supply private subnets. |
| `ingress_cidr_blocks` | `[]` | Approved HTTPS CIDR sources. No sources are opened by default. Avoid broad CIDRs; public ingress must use the WAF path. |
| `ingress_security_group_ids` | `[]` | Approved HTTPS source security groups. Use the WAF security group for public ingress. |
| `certificate_arn` | `null` | ACM certificate ARN. A null value omits the HTTPS listener. |
| `waf_web_acl_arn` | `null` | Required for public load balancers. WAF itself is managed by the enterprise ingress/WAF stack. |
| `target_port` | `443` | HTTPS target port. |
| `target_type` | `ip` | Target group type: instance, ip, or lambda. |
| `health_check_path` | `/` | HTTPS health-check path. |
| `log_bucket_name` | `null` | Central S3 bucket from the existing monitoring/logging module. Configure it to enable ALB access logs. |
| `log_bucket_prefix` | `load-balancers` | Access log prefix. |
| `data_classification` | `Internal` | Approved classification; used to describe the workload and inform downstream controls. |
| `tags` | Required-key placeholder map | Must include the organization and client-required tag keys. `cost-center` must be an approved FIN-PLATFORMS value; the `service-class` resource tag is set from `service_class`. |

## Outputs

`load_balancer_arn`, `load_balancer_dns_name`, `load_balancer_name`, `security_group_id`, `target_group_arn`, and `https_listener_arn` (null until a certificate ARN is supplied).

## Rules and patterns applied

- The approved AWS locations are limited to `eu-west-2`, `eu-west-1` and `eu-central-1`; the caller must configure the AWS provider for the same region. This implements `LOC-AWS` and the residency decision in `CLI-021` / `CTL-DAT-001` for this resource. Personal-data processing and any data release still require application-level controls.
- The resource name uses the `nwd-<platform>-<environment>[-<component>]` convention and carries the mandatory organization and client financial tags. The cost-center is checked against the approved platform values. Production service class is constrained to Silver or Gold.
- Ingress is internal by default. Public ingress requires a supplied enterprise WAF ACL. TLS 1.2 or newer is enforced for HTTPS listener and target traffic; the certificate is supplied through ACM. The module does not create or manage certificates or KMS keys.
- The service class controls deletion protection; multi-AZ operation is enforced by requiring at least two subnets and cross-zone balancing is enabled. This load balancer does not itself create backup plans; use the existing backup module and service-class backup policies for workload data.
- Baseline patterns followed: PAT-001 Cloud Landing Zone, PAT-002 Hub-and-Spoke Network, PAT-003 Multi-Account / Subscription Segmentation, PAT-004 Identity Federation and SSO, PAT-005 Hybrid Connectivity, PAT-026 Multi-AZ High Availability, and PAT-032 Zero Trust Access.
- The existing `modules/aws/load-balancer` is the established load-balancer implementation. Reuse/review it before adopting this module rather than maintaining parallel implementations. Existing landing-zone, key-vault, monitoring, backup, and IAM modules should provide network placement, certificate/key workflows, central logging, workload backup, and identity integrations respectively.
- Terraform state, locking, encryption, pipeline approvals, account placement, Sentinel forwarding, ServiceNow CMDB registration, GuardDuty, Config/Security Hub, Rapid7, and daily drift checking are estate/workload integration responsibilities, not resources created by this module. Use the client's approved pipeline and landing-zone controls.

## Fallbacks and production checks

- With `vpc_id = null`, the default VPC is discovered. With `subnet_ids = null`, all subnets in that VPC are discovered; Terraform checks that at least two exist, but does not determine whether they are private. Supply the landing-zone VPC and appropriate subnets for production.
- With `certificate_arn = null`, the ALB and target group are still created but no HTTPS listener is created. Supply an ACM certificate for service traffic.
- With `log_bucket_name = null`, ALB access logging is not configured. Supply the central logging module's S3 bucket and ensure its policy, encryption, retention, and Sentinel forwarding are configured. The bucket is not created here.
- Security group egress permits target traffic; ingress is absent unless sources are supplied. Public traffic must be constrained to the enterprise WAF path and its approved source security group.
- Use the caller's encrypted, locked, versioned per-environment Terraform state backend and the existing module registry/pipeline. Confirm account and environment separation through the landing zone.

## Provider recommendations

Follows AWS Well-Architected security and reliability practices with private-by-default ingress, restricted HTTPS, invalid-header dropping, multi-AZ subnet requirements, and deletion protection for higher service classes. Cost and operational controls include explicit class tagging and optional centralized access logging; operational logging is incomplete until a central log bucket is supplied.
