# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Terraform infrastructure repository for the cornjacket platform, currently implementing multi-environment VPC/networking infrastructure.

## Commands

```bash
# Initialize Terraform (run from environment directory, e.g., dev/)
terraform init -backend-config=dev.tfbackend

# Plan changes
terraform plan

# Apply changes
terraform apply

# Format check
terraform fmt -check -recursive

# Validate configuration
terraform validate
```

## Architecture

The repository follows a module-per-environment pattern:
- Reusable modules live in `modules/` subdirectories
- Environment instances (dev, staging, prod) each have their own directory that instantiates modules
- State is stored in S3 (`cornjacket-terraform-state`) with native locking via `use_lockfile = true`

## Critical Standards (from PLATFORM-STANDARDS.md)

These are non-negotiable requirements:

- **Terraform >= 1.10.0** (required for S3 native state locking)
- **Module versions: exact pins only** (`version = "5.5.2"`, never `~> 5.0`)
- **Provider versions:** Always declare in `required_providers` block
- **Backend:** Partial configuration pattern (empty backend block + `.tfbackend` file)
- **Authentication:** Use `AWS_PROFILE` env var, never hardcode
- **Tag key is `Env`**, not `Environment`
- **Naming:** Describe purpose, avoid type suffixes like `-vpc`, `-sg`

## Required Tags (via provider default_tags)

| Key | Value |
|-----|-------|
| `Project` | `cornjacket-platform` |
| `ManagedBy` | `Terraform` |
| `Owner` | `platform-team` |
| `Env` | environment name |

## Current Work: platform-infra-networking

See `platform-infra-networking/SPECIFICATION.md` for the detailed spec. Key points:
- Module interface is closed (exactly 4 inputs, 4 outputs)
- NAT gateway behavior is derived from environment name, not a direct input
- Metadata exported to SSM Parameter Store at `/{environment}/networking/*`
