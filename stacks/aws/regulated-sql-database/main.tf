locals {
  environment_code = {
    "Development"      = "dev"
    "Staging / UAT"    = "stg"
    "Production"       = "prod"
    "Test"             = "test"
    "Disaster recovery" = "dr"
  }[var.environment]
}

module "key_vault" {
  source = "../../../modules/aws/key-vault"

  region           = var.region
  business_platform = var.business_platform
  environment      = var.environment
  component        = "${var.name_prefix}-key"
  service_class    = var.service_class
  tags             = var.tags
}

module "sql_database" {
  source = "../../../modules/aws/sql-database"

  region               = var.region
  client_id            = "nwd"
  business_platform    = var.business_platform
  environment          = var.environment
  component            = "${var.name_prefix}-db"
  database_name        = var.database_name
  master_username      = var.master_username
  service_class        = var.service_class
  instance_class       = var.instance_class
  allocated_storage    = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  subnet_ids           = var.subnet_ids
  db_subnet_group_name = var.db_subnet_group_name
  vpc_id               = var.vpc_id
  security_group_ids   = var.security_group_ids
  kms_key_arn          = module.key_vault.kms_key_arn
  tags                 = var.tags
}

module "monitoring" {
  source = "../../../modules/aws/monitoring"

  client_id        = "nwd"
  region           = var.region
  platform         = var.business_platform
  environment_code = local.environment_code
  environment      = var.environment
  component        = "${var.name_prefix}-monitoring"
  service_class    = var.service_class
  kms_key_arn      = module.key_vault.kms_key_arn
  tags             = var.tags
}

module "backup" {
  source = "../../../modules/aws/backup"

  region                 = var.region
  business_platform      = var.business_platform
  environment            = var.environment
  service_class          = var.service_class
  backup_schedule        = var.backup_schedule
  cross_account_vault_arn = var.cross_account_vault_arn
  tags                   = var.tags
}
