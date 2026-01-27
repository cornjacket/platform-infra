locals {
  # NAT Gateway strategy based on environment
  # dev: disabled, staging: single, prod: one per AZ
  enable_nat     = var.environment != "dev" && var.enable_nat_gateway
  single_nat     = var.environment == "staging"
  one_nat_per_az = var.environment == "prod"

  # Gap-based CIDR allocation
  # Private: blocks 0-1, Public: blocks 100+
  # Gaps reserved for database (2-3), cache (4-5), future (6+)
  private_subnet_offsets = [0, 1]
  public_subnet_offsets  = [100, 101]
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.5.2"

  name = "platform-networking-${var.environment}"
  cidr = var.vpc_cidr
  azs  = var.azs

  private_subnets = [for offset in local.private_subnet_offsets : cidrsubnet(var.vpc_cidr, 8, offset)]
  public_subnets  = [for offset in local.public_subnet_offsets : cidrsubnet(var.vpc_cidr, 8, offset)]

  private_subnet_tags = {
    Tier = "Private"
  }

  public_subnet_tags = {
    Tier = "Public"
  }

  enable_nat_gateway     = local.enable_nat
  single_nat_gateway     = local.single_nat
  one_nat_gateway_per_az = local.one_nat_per_az

  enable_dns_hostnames = true
  enable_dns_support   = true
}
