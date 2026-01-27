module "platform_vpc" {
  source = "../modules/platform-vpc"

  environment        = local.environment
  vpc_cidr           = "10.0.0.0/16"
  azs                = ["us-east-2a", "us-east-2b"]
  enable_nat_gateway = false
}
