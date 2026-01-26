# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Terraform infrastructure for multi-environment AWS VPC networking (dev, staging, prod). Uses a wrapper-module pattern where `modules/platform-vpc/` contains the core logic and environment directories pass configuration values.

## Commands

All commands run from an environment directory (e.g., `dev/`):

```bash
# Initialize with backend config
terraform init -backend-config=dev.tfbackend

# Plan and apply
terraform plan
terraform apply

# Format all Terraform files
terraform fmt -recursive

# Validate configuration
terraform validate
```

Requires Terraform >= 1.10.0 (uses S3 native state locking). Manage versions with `tfenv`.

## Architecture

### Wrapper-Module Pattern

```
modules/platform-vpc/     # Reusable VPC module (closed contract)
├── main.tf               # Wraps terraform-aws-modules/vpc/aws v5.5.2
├── variables.tf          # 4 inputs only: environment, vpc_cidr, azs, enable_nat_gateway
├── outputs.tf            # 4 outputs: vpc_id, private_subnets, public_subnets, vpc_cidr_block
└── ssm.tf                # Exports vpc_id and private_subnets to SSM at /${env}/networking/

dev/                      # Environment config (staging/, prod/ follow same pattern)
├── main.tf               # Module instantiation with env-specific values
├── provider.tf           # Backend "s3" {} + provider with default_tags
└── dev.tfbackend         # Partial backend config (bucket, key, region, use_lockfile)
```

### Key Design Constraints

- **Closed Module Interface**: The module exposes exactly 4 input variables. Do not add more. Implementation details (NAT strategy, subnet sizing) are derived internally from `environment`.
- **Convention Over Configuration**: Callers specify *what* (environment), module determines *how* (NAT config, naming).
- **NAT Gateway Logic**: Derived from environment variable in module:
  - dev: No NAT (`enable_nat_gateway = false`)
  - staging: Single NAT (`single_nat_gateway = true`)
  - prod: One per AZ (`one_nat_gateway_per_az = true`)

### CIDR Allocation

Uses gap-based approach with +100 offset for public subnets:
- Private: floors 0, 1, ... (e.g., 10.0.0.0/24, 10.0.1.0/24)
- Public: floors 100, 101, ... (e.g., 10.0.100.0/24, 10.0.101.0/24)

### State Management

S3 backend with native locking (`use_lockfile = true`). Bucket: `cornjacket-terraform-state` in us-east-1.

### Provider Tags

Required default_tags keys: `Project`, `ManagedBy`, `Owner`, `Env` (not "Environment").
