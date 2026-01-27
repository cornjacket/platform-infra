module "platform_vpc" {
  source = "../modules/platform-vpc"

  environment        = "dev"
  vpc_cidr           = "10.0.0.0/16"
  azs                = ["us-east-2a", "us-east-2b"]
  enable_nat_gateway = false
}
