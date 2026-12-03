module "vm" {
  source = "../.."

  tenant_id           = "nwd"
  platform            = "fin"
  environment         = "Production"
  region              = "eu-west-1"
  ami_id              = "ami-0123456789abcdef0"
  instance_type       = "t3.large"
  subnet_id           = "subnet-0123456789abcdef0"
  security_group_ids  = ["sg-0123456789abcdef0"]
  kms_key_arn         = "arn:aws:kms:eu-west-1:123456789012:key/11111111-2222-3333-4444-555555555555"
  root_volume_size    = 80
  owner               = "platform-ops"
  cost_centre         = "CC-1100"
  application         = "payments"
  business_unit       = "finance"
  data_classification = "Confidential"

  tags = {
    Owner              = "platform-ops"
    CostCentre         = "CC-1100"
    Environment        = "Production"
    Application        = "payments"
    BusinessUnit       = "finance"
    DataClassification = "Confidential"
    ServiceClass       = "Silver"
  }
}
