# vm (AWS)

This module creates a hardened AWS EC2 virtual machine for ACME Bank. It is private by default, uses customer-managed KMS encryption for all EBS volumes, requires IMDSv2, disables public IP assignment, and applies the organisation’s mandatory tags.

## What it does
- Creates one `aws_instance`
- Enforces encrypted root and data volumes
- Uses customer-managed KMS encryption
- Requires approved AWS regions only
- Applies mandatory organisational tags
- Keeps the instance private by default

## Inputs
See `variables.tf` for the full list. The key inputs are:
- `tenant_id`: must be `nwd`
- `region`: must be `eu-west-1` or `eu-central-1`
- `subnet_id`: supplied by the existing network module
- `security_group_ids`: supplied by the existing network module
- `kms_key_arn`: customer-managed KMS key ARN
- `tags`: additional tags merged with mandatory organisation tags

### Mandatory tags
The module requires these tag keys:
- `Owner`
- `CostCentre`
- `Environment`
- `Application`
- `BusinessUnit`
- `DataClassification`

### Data residency
Because organisation `data_residency` is `yes`, deployment is restricted to the approved AWS locations from `LOC-AWS`:
- `eu-west-1`
- `eu-central-1`

## Outputs
- `instance_id`
- `instance_arn`
- `private_ip`
- `tags`

## Rules applied
- `CLI-001`: tenant identifier is validated as `nwd`
- `CLI-002`: module is AWS-only by design
- `CLI-008`: no secrets are stored in the module; sensitive `user_data` is accepted only as input
- `CLI-009`: instance is private by default with no public IP
- `CLI-012`: encryption uses customer-managed KMS keys
- `CLI-014`: logging should be integrated by the caller into Sentinel-compatible pipelines
- `CLI-016`: operational ownership and CMDB registration are documented as a caller responsibility
- `CLI-017`: backup is delegated to AWS Backup by the caller; instance volumes are encrypted for backup compatibility
- `CLI-018`: mandatory cost and governance tags are required and validated
- `CLI-020`: data classification tag is validated against approved classifications
- `CLI-021`: region is restricted to approved EU AWS regions for residency-sensitive data
- `CLI-022`: Terraform is used as the IaC tool
- `CLI-023`: the module is compatible with encrypted, locked, versioned remote state
- `CLI-024`: support ownership is documented for the platform team
- `CLI-025`: design authority approval is a process requirement
- `LOC-AWS`: region validation restricts deployment to `eu-west-1` and `eu-central-1`
- `SLA-Silver`: suitable for production when the caller chooses Silver service class behavior
- `SLA-Gold`: suitable for production when the caller chooses Gold service class behavior
- `POL-SLA-01`: production use is expected only with Silver or Gold service class
- `FIN-PLATFORMS`: `cost_centre` is validated against approved cost centers
- `LZ-ORG-01`: supports separate accounts per environment through caller inputs
- `LZ-ORG-02`: supports one account per business platform and environment
- `LZ-ORG-03`: supports separate non-production handling through caller inputs
- `LZ-ORG-04`: naming convention is implemented in `locals`
- `LZ-IAM-01`: identity federation is assumed to be configured outside this module
- `LZ-IAM-02`: role model is left to the caller's IAM design
- `LZ-IAM-03`: privileged access is externalised to CyberArk and PIM
- `LZ-IAM-04`: break-glass access is handled outside the module
- `LZ-IAM-05`: pipeline identity is a caller concern
- `LZ-IAM-06`: no static credentials are created by this module
- `LZ-NET-01`: the module consumes private network inputs from the existing network module
- `LZ-NET-03`: hybrid connectivity is an estate-level design, not created here
- `LZ-NET-04`: egress is controlled by the surrounding network
- `LZ-NET-05`: ingress is expected to use approved WAF / load balancer patterns outside this module
- `LZ-NET-06`: separation between environments is preserved by requiring caller-supplied placement inputs
- `LZ-SEC-01`: threat detection agents and connectors are a caller responsibility
- `LZ-SEC-02`: posture management is a caller responsibility
- `LZ-SEC-03`: vulnerability scanning is a caller responsibility
- `LZ-SEC-04`: public access is disabled by default
- `LZ-LOG-01`: audit logging is a caller responsibility
- `LZ-LOG-02`: Sentinel integration is a caller responsibility
- `LZ-LOG-03`: log retention is handled in the logging platform, not this module
- `LZ-KEY-01`: KMS key ownership is customer-managed
- `LZ-KEY-02`: key rotation is a caller responsibility on the KMS key
- `LZ-BCK-01`: AWS Backup is expected to protect this instance via caller-managed policy
- `LZ-BCK-02`: backup copies are handled outside the module
- `LZ-BCK-03`: backup retention is aligned to the chosen service class externally
- `LZ-BCK-04`: restore testing is external to this module
- `LZ-FIN-01`: budget monitoring is external to the module
- `LZ-FIN-02`: mandatory financial tags are enforced
- `LZ-OPS-01`: CMDB registration is a caller process
- `LZ-OPS-02`: patching is a caller process
- `LZ-OPS-03`: drift detection is a caller process
- `CTL-ID-001`: no static credentials are created in the module
- `CTL-NET-001`: application and data tiers are private by default
- `CTL-ENC-001`: encryption at rest uses customer-managed keys and IMDSv2 is enforced
- `CTL-LOG-001`: this module is ready for central logging integration but does not create log pipelines
- `CTL-BCK-001`: backup alignment is externalised to AWS Backup policies
- `CTL-FIN-001`: mandatory financial tags are enforced by validation
- `CTL-DAT-001`: personal data placement is restricted by region validation
- `CTL-ENV-001`: supports separate environment deployment by design
- `CTL-OPS-001`: CMDB registration is documented as an operational requirement
- `FRAMEWORKS`: design considerations reflect CIS, ISO 27001, GDPR, and AWS CIS foundations
- `APR-01` to `APR-06`: approval workflows are documentation-only and handled by the delivery process

## Patterns applied
- `PAT-014`
- `PAT-038`

## Provider recommendations
- Security: encrypted volumes with customer-managed KMS keys and IMDSv2 required
- Reliability: no public IP by default and termination protection available as an option
- Operational excellence: the module exposes clear outputs for CMDB and downstream automation
- Cost optimisation: uses a single instance resource and only optional extra EBS volumes

## Example
```hcl
module "vm" {
  source = "./modules/vm"

  tenant_id     = "nwd"
  platform      = "fin"
  environment   = "Production"
  region        = "eu-west-1"
  ami_id        = "ami-0123456789abcdef0"
  instance_type = "t3.large"
  subnet_id     = module.network.private_subnet_id
  security_group_ids = [module.network.vm_security_group_id]
  kms_key_arn   = aws_kms_key.vm.arn

  root_volume_size = 80
  owner            = "platform-ops"
  cost_centre      = "CC-1100"
  application      = "payments"
  business_unit    = "finance"
  data_classification = "Confidential"

  tags = {
    Owner             = "platform-ops"
    CostCentre        = "CC-1100"
    Environment       = "Production"
    Application       = "payments"
    BusinessUnit      = "finance"
    DataClassification = "Confidential"
    ServiceClass      = "Silver"
  }
}
```
