resource "aws_ssm_parameter" "vpc_id" {
  name  = "/${var.environment}/networking/vpc_id"
  type  = "String"
  value = module.vpc.vpc_id
}

resource "aws_ssm_parameter" "private_subnets" {
  name  = "/${var.environment}/networking/private_subnets"
  type  = "StringList"
  value = join(",", module.vpc.private_subnets)
}
