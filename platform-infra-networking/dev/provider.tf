terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }

  backend "s3" {}
}

provider "aws" {
  region = "us-east-2"

  default_tags {
    tags = {
      Project   = "cornjacket-platform"
      ManagedBy = "Terraform"
      Owner     = "platform-team"
      Env       = local.environment
    }
  }
}
