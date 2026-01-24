# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Terraform infrastructure for Cornjacket platform VPC networking across multiple AWS environments (dev, staging, prod). Uses a wrapper-module pattern where `modules/platform-vpc/` contains the shared logic and environment directories (`dev/`, `staging/`, `prod/`) provide environment-specific configurations.

## Common Commands

```bash
# Initialize Terraform (from environment directory, e.g., dev/)
terraform init -backend-config=dev.tfbackend

# Plan and apply changes
terraform plan
terraform apply

# Format and validate
terraform fmt -recursive
terraform validate
```

## Architecture

### Module Pattern
- **Local wrapper module** at `modules/platform-vpc/` calls the official `terraform-aws-modules/vpc/aws` module
- Environment directories instantiate the module with environment-specific values
- Module outputs are exported to AWS SSM Parameter Store at `/${environment}/networking/`

### Module Interface (Closed Contract)
The module exposes exactly 4 input variables:
- `environment` - Target environment name (dev, staging, prod)
- `vpc_cidr` - Primary CIDR block
- `azs` - List of availability zones
- `enable_nat_gateway` - Controls NAT Gateway (false for dev)

Internal behaviors (NAT strategy, subnet sizing) are derived from `environment` variable, not exposed as inputs.

### State Management
- S3 backend with native locking (`use_lockfile = true`) - no DynamoDB required
- Partial configuration via `{env}.tfbackend` files
- Bucket: `cornjacket-terraform-state` in us-east-1

### Subnet Strategy
- Gap-based CIDR allocation using `cidrsubnet()` with +100 offset for public subnets
- Private subnets: floors 0-15, Public subnets: floors 100-115
- All subnets tagged with `Tier = "Public"` or `Tier = "Private"`

### NAT Gateway by Environment
- **Dev**: Disabled (cost optimization)
- **Staging**: Single NAT (cost-efficient)
- **Prod**: One per AZ (high availability)

## Key Constraints

- Terraform >= 1.10.0 required (for S3 native locking)
- Pin exact module versions (e.g., `version = "5.5.2"`)
- No hardcoded AWS profiles - use `AWS_PROFILE` env var
- Resource names: `platform-networking-{env}` (no type suffixes)
- Provider must include default_tags: Project, ManagedBy, Owner, Env
