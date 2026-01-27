# platform-infra-networking

Multi-environment VPC infrastructure for the cornjacket platform.

## Module Interface

### Inputs (exactly 3)

| Variable | Type | Required | Description |
|----------|------|----------|-------------|
| `environment` | string | yes | Environment name: dev, staging, or prod |
| `vpc_cidr` | string | yes | VPC CIDR block (e.g., 10.0.0.0/16) |
| `azs` | list(string) | yes | Availability zones to use |

This interface is closed. Do not add additional inputs.

### Outputs (exactly 4)

| Output | Type | Description |
|--------|------|-------------|
| `vpc_id` | string | VPC identifier |
| `private_subnets` | list(string) | Private subnet IDs |
| `public_subnets` | list(string) | Public subnet IDs |
| `vpc_cidr_block` | string | VPC CIDR block |

## Behaviors

### Subnet Strategy
- 2 private subnets + 2 public subnets
- Private subnets tagged `Tier = "Private"`
- Public subnets tagged `Tier = "Public"`

### CIDR Allocation
Use gap-based allocation that reserves space for future subnet tiers:

```
With a /16 VPC, allocate subnets in blocks with gaps between them:

Block 0-1:   Private subnets (current)
Block 2-3:   Reserved for database tier
Block 4-5:   Reserved for cache tier
Block 6+:    Reserved for future growth
Block 100+:  Public subnets (current)
```

Use `cidrsubnet()` with offsets that leave room for growth. Do not pack subnets consecutively (e.g., indices 0,1,2,3). Leave gaps.

### NAT Gateway Strategy
Derived from `environment` variable, not exposed as separate inputs:

| Environment | NAT Behavior |
|-------------|--------------|
| dev | Disabled (cost savings) |
| staging | Single NAT (cost-efficient) |
| prod | One per AZ (high availability) |

### Metadata Export
Publish to AWS SSM Parameter Store:
- `/{environment}/networking/vpc_id` (String)
- `/{environment}/networking/private_subnets` (StringList)

Create these as separate `aws_ssm_parameter` resources in a dedicated `ssm.tf` file.

### Naming
VPC name: `platform-networking-{environment}`

## Directory Structure

```
platform-infra-networking/
├── modules/platform-vpc/
│   ├── main.tf          # VPC module wrapper
│   ├── variables.tf     # Input variables
│   ├── outputs.tf       # Output values
│   └── ssm.tf           # SSM parameter resources
└── dev/
    ├── main.tf          # Module instantiation, uses local.environment
    ├── provider.tf      # Terraform + provider blocks, uses local.environment in tags
    ├── dev.locals.tf    # Single source of truth for environment name
    └── dev.tfbackend    # Backend config values (must still hardcode env in bucket/key)
```

## Platform Standards

**You MUST follow all standards in PLATFORM-STANDARDS.md.** Key requirements:

| Requirement | Details |
|-------------|---------|
| Terraform version | `required_version = ">= 1.10.0"` in terraform block |
| Provider version | Declare in `required_providers` block |
| Module versions | Exact pins only (e.g., `"5.5.2"`, never `"~> 5.0"`) |
| Backend | Partial configuration: empty `backend "s3" {}` + separate .tfbackend file |
| State locking | `use_lockfile = true` in .tfbackend file |
| Tags | Via provider `default_tags` block, NOT module tags argument |
| Tag keys | Project, ManagedBy, Owner, Env (not "Environment") |

## Deliverables

1. Local module at `modules/platform-vpc/` wrapping terraform-aws-modules/vpc/aws
2. Dev environment at `dev/` with separate main.tf, provider.tf, dev.locals.tf, and dev.tfbackend files
3. Module instance must be named `platform_vpc`
4. SSM parameters in dedicated ssm.tf file
5. Environment name defined in `dev.locals.tf` and referenced via `local.environment`
