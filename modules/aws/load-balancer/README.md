# AWS Application Load Balancer module

Creates an AWS Application Load Balancer, an HTTPS listener, an HTTPS target group, and a dedicated security group. The ALB is internal by default, spans at least two supplied subnets, enables access logging and deletion protection, and uses a TLS 1.2-or-higher listener policy. Internet-facing use requires an existing AWS WAFv2 regional web ACL.

The module does not create a VPC, subnets, ACM certificate, WAF ACL, application targets, access-log bucket, or key. Supply existing infrastructure from the organisation's landing zone and other approved modules. Configure the caller's AWS provider using the approved federated pipeline identity; this module contains no provider block or credentials.

## Inputs

| Name | Required | Description |
|---|---:|---|
| `region` | No | Region assertion, default `eu-west-1`; must be `eu-west-1` or `eu-central-1` and match the caller's AWS provider configuration. |
| `platform` | Yes | Approved business-platform slug: `fin`, `hr`, `eng`, `mfg`, `ops`, `prc`, `cus`, or `ent`. |
| `environment` | Yes | Lowercase environment slug included in the name and matched against the `Environment` tag. |
| `component` | Yes | Lowercase component slug; full ALB name must be no longer than 32 characters. |
| `vpc_id` | Yes | Existing workload VPC ID. |
| `subnet_ids` | Yes | At least two distinct subnet IDs in separate Availability Zones, in the supplied VPC. |
| `internal` | No | Defaults to `true`. Set to `false` only for approved public ingress. |
| `ingress_cidrs` | Yes | Valid IPv4 CIDRs allowed on port 443. For a public ALB, use approved WAF egress CIDRs, not unrestricted internet CIDRs. |
| `target_security_group_id` | Yes | Existing target security group; ALB egress is limited to it on `target_port`. |
| `target_port` | No | Target HTTPS port, default `443`. |
| `target_type` | No | `instance` or `ip`, default `ip`. Register targets separately. |
| `health_check_path` | No | HTTPS health-check path, default `/health`. |
| `certificate_arn` | Yes | Existing regional ACM certificate ARN for the listener. |
| `web_acl_arn` | Conditional | Existing regional WAFv2 web ACL ARN; required when `internal = false`. |
| `access_logs_bucket_name` | Yes | Existing same-region S3 bucket, with ALB delivery permissions and encryption configured. |
| `access_logs_prefix` | No | S3 key prefix, default `load-balancer`. |
| `tags` | Yes | Tag map including all mandatory organisation and client keys and validated platform, cost center, service class, environment, and data classification. |

## Outputs

| Name | Description |
|---|---|
| `load_balancer_arn` | ALB ARN. |
| `load_balancer_dns_name` | ALB DNS name. |
| `load_balancer_zone_id` | ALB canonical hosted zone ID. |
| `security_group_id` | ALB security group ID; allow target inbound HTTPS from this group. |
| `target_group_arn` | HTTPS target group ARN for registering targets. |

## Usage

```hcl
module "application_lb" {
  source = "<approved-private-registry-path>"

  region                  = "eu-west-1"
  platform                = "fin"
  environment             = "production"
  component               = "payments"
  vpc_id                  = var.workload_vpc_id
  subnet_ids              = var.private_subnet_ids
  ingress_cidrs           = var.enterprise_waf_egress_cidrs
  target_security_group_id = var.application_security_group_id
  certificate_arn         = var.acm_certificate_arn
  access_logs_bucket_name = var.alb_logs_bucket_name
  internal                = true

  tags = {
    Owner             = "Payments"
    CostCentre        = "CC-1100"
    Environment       = "production"
    Application       = "payments"
    BusinessUnit      = "Finance"
    DataClassification = "Confidential"
    business-platform = "fin"
    service-class     = "Gold"
  }
}
```

For approved public ingress, set `internal = false`, provide `web_acl_arn`, and restrict `ingress_cidrs` to the enterprise WAF's approved egress sources. The WAF ACL and its managed rules are managed outside this module.

## Rules and patterns applied

- `CLI-001`, `LZ-ORG-04`: naming is built in locals as `nwd-<platform>-<env>-<component>`; inputs are constrained to AWS ALB naming limits.
- `LOC-AWS`, `CLI-003`, `CLI-021`, `CTL-DAT-001`: region input is limited to `eu-west-1` and `eu-central-1`, consistent with the AWS-approved locations and personal-data residency rule. This is a region assertion only: the caller must configure the AWS provider for the same region.
- `CLI-009`, `LZ-NET-05`, `CTL-NET-001`: private ingress is the default; public ingress requires an existing WAF ACL. Security group ingress is explicit and egress is restricted to the target security group and HTTPS target port.
- `CLI-010`, `LZ-NET-01`, `LZ-NET-03`: the module consumes existing subnets in the governed hub-and-spoke VPC; hybrid links and hub routing are landing-zone responsibilities.
- `LZ-NET-06`, `CTL-ENV-001`, `LZ-ORG-01`, `LZ-ORG-02`, `LZ-ORG-03`, `CLI-005`: deploy in the account and environment designated for the business platform; environment separation and account placement are provided by the landing zone.
- `PAT-APP-001-R03`, `CTL-ENC-001`: listener traffic uses an AWS TLS policy supporting TLS 1.2 and TLS 1.3; traffic to targets uses HTTPS. The target service must present and maintain its own TLS configuration.
- `CLI-018`, `LZ-FIN-02`, `FIN-PLATFORMS`, `CTL-FIN-001`: tags are mandatory and validated, including organisation tag keys, approved cost centers and matching business-platform, and service class. Production disallows Bronze.
- `CLI-020`: DataClassification is validated against the organisation's listed classifications.
- `CLI-014`, `LZ-LOG-01`, `LZ-LOG-02`, `LZ-LOG-03`, `CTL-LOG-001`: ALB access logging is enabled to the supplied S3 bucket. The organisation's central log archive, Sentinel forwarding, and 90-day hot / one-year archive retention must be configured in the landing zone or logging service.
- `CLI-016`, `LZ-OPS-01`, `CTL-OPS-001`: deployment registration in ServiceNow and support ownership are operational pipeline requirements; the application team must ensure CI registration.
- `CLI-022`, `CLI-023`, `LZ-OPS-03`: this is a Terraform module for pipeline-based deployment. The caller is responsible for the approved per-environment remote state configuration, encryption, locking, versioning, and drift checks.
- `CLI-024`, `CLI-025`, `APR-01`, `APR-02`, `APR-03`, `APR-04`, `APR-05`, `APR-06`: support ownership, Cloud Design Authority review, applicable cost approvals, public-ingress security approval, production change approval, and deviation/new-pattern approvals are workflow requirements; this module cannot implement them.
- `SLA-Bronze`, `SLA-Silver`, `SLA-Gold`, `POL-SLA-01`, `LZ-BCK-03`: the required `service-class` tag is checked and Bronze is rejected in production. The ALB is deployed across multiple subnets and has deletion protection. Backup retention is not applicable to this stateless ALB; backup policy for dependent stateful services must follow the selected class.
- `LZ-SEC-01`, `LZ-SEC-02`, `LZ-SEC-03`, `LZ-SEC-04`, `FRAMEWORKS`: GuardDuty, AWS Config/Security Hub CIS checks, Rapid7, SCP guardrails, and framework evidence are account/landing-zone controls and must already be enabled by the AWS platform team.

The ALB itself does not persist application data requiring a customer-managed encryption key. Its access-log bucket is external and must have the client's required encryption, access controls, and retention configured. Configure ACM certificates and backend certificates through approved security processes.

## Patterns followed

- `PAT-002` — Hub-and-spoke network: consumes existing workload VPC subnets and keeps network topology and central inspection in the landing zone.
- `PAT-003` — Multi-account segmentation: deploy into the designated platform/environment account; account separation is external to this module.
- `PAT-026` — Multi-AZ high availability: requires at least two distinct subnets for ALB placement.

## Provider recommendations

- Security: private-by-default exposure, explicit security-group rules, WAF association for public ALBs, strict TLS policy, and invalid-header dropping.
- Reliability: multi-subnet ALB placement, target health checks, and deletion protection.
- Operational excellence: ALB access logs enabled and outputs exposed for downstream registration and target configuration.
- Cost optimisation: register only required application targets and monitor ALB capacity and access-log storage usage.

## Operational prerequisites and limitations

- Configure the caller's AWS provider with short-lived federated identity. Do not place credentials in Terraform configuration or state inputs.
- Ensure the access-log bucket policy permits ALB log delivery, and apply the required customer-managed encryption and retention policy to that bucket.
- Register targets with the returned target group ARN. Permit inbound traffic on `target_port` from the returned ALB security group ID in the target security group.
- ALB WAF association requires a regional WAFv2 ACL in the same region. Public exposure requires the enterprise's WAF and security approval.
- This module does not create target registrations, DNS records, ACM certificates, WAF rules, network routes, or central SIEM integration.
