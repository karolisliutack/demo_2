data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.name
}

module "kms" {
  source = "./modules/kms"

  environment = var.environment
  account_id  = local.account_id
}

module "dynamodb" {
  source = "./modules/dynamodb"

  environment = var.environment
  kms_key_arn = module.kms.key_arn
}

module "vpc" {
  source = "./modules/vpc"

  environment = var.environment
  vpc_cidr    = var.vpc_cidr
  aws_region  = var.aws_region
}

module "iam" {
  source = "./modules/iam"

  environment        = var.environment
  account_id         = local.account_id
  aws_region         = var.aws_region
  dynamodb_table_arn = module.dynamodb.table_arn
  kms_key_arn        = module.kms.key_arn
}

module "lambda" {
  source = "./modules/lambda"

  environment         = var.environment
  lambda_role_arn     = module.iam.lambda_role_arn
  filename            = "${path.module}/../lambda/health_check.zip"
  dynamodb_table_name = module.dynamodb.table_name
  subnet_ids          = module.vpc.private_subnet_ids
  security_group_id   = module.vpc.lambda_security_group_id
}

module "api_gateway" {
  source = "./modules/api_gateway"

  environment          = var.environment
  lambda_function_name = module.lambda.function_name
  lambda_invoke_arn    = module.lambda.invoke_arn
}
