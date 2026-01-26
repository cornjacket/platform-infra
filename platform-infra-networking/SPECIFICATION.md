# platform-infra-networking

Multi-environment VPC infrastructure for the cornjacket platform.

## Module Interface

### Inputs (exactly 4)

| Variable | Type | Required | Description |
|----------|------|----------|-------------|
| `environment` | string | yes | Environment name: dev, staging, or prod |
| `vpc_cidr` | string | yes | VPC CIDR block (e.g., 10.0.0.0/16) |
| `azs` | list(string) | yes | Availability zones to use |
| `enable_nat_gateway` | bool | no | Enable NAT gateway (default: false) |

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
- Use gap-based CIDR allocation leaving room for future tiers (database, cache)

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

### Naming
VPC name: `platform-networking-{environment}`

## Directory Structure

```
platform-infra-networking/
├── modules/platform-vpc/    # Reusable module
└── dev/                     # Environment instance (staging/prod follow same pattern)
```

## Platform Standards

All infrastructure must follow cornjacket platform standards:

- **Terraform:** Version >= 1.10.0
- **State:** S3 backend with native locking, partial configuration via .tfbackend files
- **State Bucket:** `cornjacket-terraform-state` in us-east-1
- **Module Versions:** Exact pins only (no ~> constraints)
- **Provider Versions:** Pin with required_providers block
- **Authentication:** Via AWS_PROFILE environment variable (no hardcoded profiles)
- **Default Tags:** Project=cornjacket-platform, ManagedBy=Terraform, Owner=platform-team, Env={environment}

## Deliverables

1. Local module at `modules/platform-vpc/` wrapping the official terraform-aws-modules/vpc/aws module
2. Dev environment configuration at `dev/` that instantiates the module
3. Module instance must be named `platform_vpc`
