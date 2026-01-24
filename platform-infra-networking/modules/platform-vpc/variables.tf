variable "environment" {
  description = "The target environment name (e.g., dev, staging, prod)"
  type        = string
}

variable "vpc_cidr" {
  description = "The primary CIDR block for the VPC"
  type        = string
}

variable "azs" {
  description = "List of availability zones"
  type        = list(string)
}

variable "enable_nat_gateway" {
  description = "Controls NAT Gateway creation"
  type        = bool
  default     = false
}
