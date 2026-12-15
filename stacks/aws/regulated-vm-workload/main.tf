locals {
  environment_title = {
    development         = "Development"
    staging             = "Staging / UAT"
    production          = "Production"
    test                = "Test"
    disaster-recovery   = "Disaster recovery"
  }[var.environment]

  environment_code = {
    development       = "dev"
    staging           = "stg"
    production        = "prod"
    test              = "test"
    disaster-recovery = "dr"
  }[var.environment]
}

module "iam" {
  source                = "../../../modules/aws/iam"
  region                = var.region
  business_platform     = var.business_platform
  environment           = var.environment
  component             = "${var.name_prefix}-iam-role"
  description           = "ACME Bank regulated VM workload IAM role"
  trusted_principal_arns = var.trusted_principal_arns
  oidc_provider_arn     = var.oidc_provider_arn
  oidc_condition_key    = var.oidc_condition_key
  oidc_subjects         = var.oidc_subjects
  permissions_boundary_arn = var.permissions_boundary_arn
  policy_statements     = var.policy_statements
  tags                  = var.tags
}

module "key_vault" {
  source            = "../../../modules/aws/key-vault"
  region            = var.region
  business_platform = var.business_platform
  environment       = local.environment_title
  component         = "${var.name_prefix}-key-vault"
  service_class     = var.service_class
  # key-vault takes the title-case environment and requires both environment tags to equal it.
  tags              = merge(var.tags, { Environment = local.environment_title, environment = local.environment_title })
}

module "vm" {
  source                = "../../../modules/aws/vm"
  region                = var.region
  business_platform     = var.business_platform
  environment           = var.environment
  component             = "${var.name_prefix}-vm"
  service_class         = var.service_class
  instance_type         = var.instance_type
  ami_id                = var.ami_id
  vpc_id                = var.vpc_id
  subnet_id             = var.subnet_id
  kms_key_arn           = module.key_vault.kms_key_arn
  instance_profile_name = var.instance_profile_name
  root_volume_size      = var.root_volume_size
  deletion_protection   = var.deletion_protection
  user_data             = var.user_data
  tags                  = var.tags
}

module "monitoring" {
  source           = "../../../modules/aws/monitoring"
  client_id        = "nwd"
  region           = var.region
  platform         = var.business_platform
  environment_code = local.environment_code
  environment      = local.environment_title
  component        = "${var.name_prefix}-monitoring"
  service_class    = var.service_class
  # No kms_key_arn: monitoring creates its own key, with a policy CloudWatch Logs and alarms can use. A key ARN
  # from another module is unknown until apply, so it cannot decide the key's count at plan time.
  alarm_topic_arn  = var.alarm_topic_arn
  tags             = var.tags
}

module "backup" {
  source            = "../../../modules/aws/backup"
  region            = var.region
  business_platform = var.business_platform
  environment       = local.environment_title
  service_class     = var.service_class
  backup_schedule   = var.backup_schedule
  cross_account_vault_arn = var.cross_account_vault_arn
  tags              = var.tags
}
