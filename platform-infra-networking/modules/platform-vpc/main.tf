locals {
  # Gap-based CIDR allocation using /20 subnets
  # Leaves room for future tiers (database, cache)
  # Layout: Public (0,1), gap (2,3), Private (4,5), gap (6,7), future (8+)
  public_subnets = [
    cidrsubnet(var.vpc_cidr, 4, 0),
    cidrsubnet(var.vpc_cidr, 4, 1)
  ]
  private_subnets = [
    cidrsubnet(var.vpc_cidr, 4, 4),
    cidrsubnet(var.vpc_cidr, 4, 5)
  ]

  # NAT gateway configuration derived from environment
  nat_config = {
    dev = {
      enable     = false
      single     = false
      one_per_az = false
    }
    staging = {
      enable     = true
      single     = true
      one_per_az = false
    }
    prod = {
      enable     = true
      single     = false
      one_per_az = true
    }
  }

  nat = local.nat_config[var.environment]
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.17.0"

  name = "platform-networking-${var.environment}"
  cidr = var.vpc_cidr
  azs  = var.azs

  private_subnets = local.private_subnets
  public_subnets  = local.public_subnets

  enable_nat_gateway     = var.enable_nat_gateway && local.nat.enable
  single_nat_gateway     = local.nat.single
  one_nat_gateway_per_az = local.nat.one_per_az

  private_subnet_tags = {
    Tier = "Private"
  }

  public_subnet_tags = {
    Tier = "Public"
  }
}
