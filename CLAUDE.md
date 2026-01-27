# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Terraform infrastructure for the cornjacket platform. Multi-environment AWS VPC networking setup.

## Commands

```bash
# Initialize terraform (from environment directory, e.g., platform-infra-networking/dev/)
terraform init -backend-config=dev.tfbackend

# Plan changes
terraform plan

# Apply changes
terraform apply

# Format terraform files
terraform fmt -recursive

# Validate configuration
terraform validate
```

## Architecture

- `platform-infra-networking/` - VPC infrastructure module and environments
  - `modules/platform-vpc/` - Reusable VPC module wrapping terraform-aws-modules/vpc/aws
  - `dev/`, `staging/`, `prod/` - Environment-specific configurations

## Critical Standards (from PLATFORM-STANDARDS.md)

These are non-negotiable requirements:

### Terraform Configuration
- `required_version = ">= 1.10.0"` (required for S3 native state locking)
- Module versions: exact pins only (`"5.5.2"`, never `"~> 5.0"`)

### State Management
Use partial configuration pattern:
1. `provider.tf`: empty `backend "s3" {}`
2. `{env}.tfbackend`: actual values including `use_lockfile = true`
3. Initialize with `-backend-config={env}.tfbackend`

### File Structure (per environment)
```
{env}/
├── main.tf        # Module instantiation only
├── provider.tf    # Terraform block + provider block
└── {env}.tfbackend
```

### Tagging
Apply via provider `default_tags` block only, never module `tags` arguments:
```hcl
provider "aws" {
  default_tags {
    tags = {
      Project   = "cornjacket-platform"
      ManagedBy = "Terraform"
      Owner     = "platform-team"
      Env       = "dev"  # Note: "Env", not "Environment"
    }
  }
}
```

### Authentication
Use `AWS_PROFILE` environment variable. Never hardcode profiles or credentials.

### Naming
Resource names describe purpose, not type. Avoid suffixes like `-vpc`, `-sg`, `-subnet`.
