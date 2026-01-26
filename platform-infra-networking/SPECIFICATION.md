# Task Specification: platform-infra-networking (Modular VPC)

## 1. Objective
Create a repeatable, multi-environment AWS VPC infrastructure for the cornjacket platform. The architecture must use a Local Module Wrapper pattern to ensure consistency between dev, staging, and prod environments while maintaining state isolation.

## 2. Design Principles
* **Convention over Configuration:** The module should encode platform conventions internally rather than exposing them as configuration options. Callers specify *what* environment they're deploying to; the module determines *how* to configure it.
* **Minimal API Surface:** Prefer fewer input variables. If a setting can be deterministically derived from existing inputs (like `environment`), it should not be a separate variable.

## 3. Directory Structure
The agent must create and populate the following structure:

platform-infra-networking/
├── modules/
│   └── platform-vpc/
│       ├── main.tf       # Logic (Calls official AWS VPC module)
│       ├── variables.tf  # The Module API (Inputs)
│       ├── outputs.tf    # The Module API (Outputs)
│       └── ssm.tf        # Metadata export to AWS SSM
├── dev/
│   ├── main.tf           # Env-specific instantiation
│   ├── provider.tf       # Backend & Provider config
│   └── dev.tfbackend     # Partial backend configuration
└── (staging/prod folders follow the same pattern as dev)

## 4. Module Interface (Contract)
The agent MUST use these exact definitions for the local module to ensure compatibility across the platform.

### modules/platform-vpc/variables.tf
* environment: (String) The target environment name (e.g., "dev", "prod").
* vpc_cidr: (String) The primary CIDR block (e.g., "10.0.0.0/16").
* azs: (List of Strings) Availability zones (e.g., ["us-east-1a", "us-east-1b"]).
* enable_nat_gateway: (Boolean) Controls NAT Gateway costs. Default should be false for Dev.

### modules/platform-vpc/outputs.tf
* vpc_id: The ID of the created VPC.
* private_subnets: List of private subnet IDs.
* public_subnets: List of public subnet IDs.
* vpc_cidr_block: The CIDR block of the VPC.

### Module Contract Constraints
* **Closed Interface:** The module MUST expose ONLY the four variables listed above. Do not add additional input variables. The module interface is intentionally minimal to enforce platform standards.
* **No Implementation Leakage:** Internal implementation details (such as NAT Gateway strategy, subnet sizing, or routing configuration) MUST NOT be exposed as input variables. These are derived internally based on the `environment` variable.

## 5. Technical Implementation Details
* **Core Logic:** Inside `modules/platform-vpc/main.tf`, utilize the official `terraform-aws-modules/vpc/aws` module.
* **Module Versioning (Best Practice):** Use exact pinned versions for all module dependencies (e.g., `version = "5.5.2"`). Avoid flexible constraints like `~> 5.0` as they can lead to non-reproducible builds and unexpected breakage from upstream changes.
* **Naming Convention:**
    * The VPC must be named `platform-networking-{env}` (e.g., `platform-networking-dev`).
    * (Best Practice) Resource names should describe purpose, not type. Do not include the resource type in the name (e.g., avoid `vpc`, `sg`, `subnet` suffixes). The resource type is already known from context (AWS console, ARN, Terraform resource type).
* **Subnet Strategy:**
    * Generate 2 Public Subnets and 2 Private Subnets.
    * Apply the tag `Tier = "Public"` to public subnets.
    * Apply the tag `Tier = "Private"` to private subnets.
* **NAT Gateway Configuration (Best Practice):** Be explicit with all NAT Gateway settings to avoid ambiguity. Configuration varies by environment:
    | Environment | `enable_nat_gateway` | `single_nat_gateway` | `one_nat_gateway_per_az` |
    |-------------|---------------------|----------------------|--------------------------|
    | **Dev**     | `false`             | N/A                  | N/A                      |
    | **Staging** | `true`              | `true`               | `false`                  |
    | **Prod**    | `true`              | `false`              | `true`                   |
    * **Dev:** No NAT Gateway to minimize costs. Use VPC endpoints or SSM Session Manager for private resource access.
    * **Staging:** Single NAT Gateway for cost efficiency. Acceptable risk for non-production workloads.
    * **Prod:** One NAT Gateway per AZ for high availability. AZ failure should not break outbound connectivity.
    * **Implementation Requirement:** These settings MUST be derived from the `environment` variable inside `main.tf`, NOT exposed as module input variables. Example:
      ```hcl
      enable_nat_gateway     = var.enable_nat_gateway
      single_nat_gateway     = var.environment == "staging"
      one_nat_gateway_per_az = var.environment == "prod"
      ```
      This encapsulates environment-specific behavior within the module, enforcing platform standards without requiring callers to understand NAT Gateway internals.
* **CIDR Allocation Strategy:**
    * Use a gap-based approach to leave room for future subnet tiers.
    * With a `/16` VPC (e.g., `10.0.0.0/16`), think of subnets as "floors" numbered 0-255:
      ```
      10.0.0.x   = Floor 0
      10.0.1.x   = Floor 1
      ...
      10.0.100.x = Floor 100
      ...
      10.0.255.x = Floor 255
      ```
    * **Offset Strategy:** Use `+100` offset for public subnets to reserve floors 0-99 for private/internal tiers:
      ```
      Floors 0-15:    Private/App subnets
      Floors 16-31:   Database subnets (future)
      Floors 32-47:   Cache subnets (future)
      Floors 48-99:   Reserved for growth
      Floors 100-115: Public subnets
      ```
    * **Implementation:** Use `cidrsubnet()` with appropriate offsets:
      ```hcl
      private_subnets = [for i, az in var.azs : cidrsubnet(var.vpc_cidr, 8, i)]       # Floors 0, 1, ...
      public_subnets  = [for i, az in var.azs : cidrsubnet(var.vpc_cidr, 8, i + 100)] # Floors 100, 101, ...
      ```
    * **Rationale:** This approach allows adding new subnet tiers (database, cache, management) in organized sections without reorganizing existing allocations.
* **Metadata Export:** Inside `modules/platform-vpc/ssm.tf`, create `aws_ssm_parameter` resources to store the `vpc_id` and `private_subnets` (as a StringList) at the path: `/${var.environment}/networking/`.
* **State Management:**
    * **Mechanism:** Use S3 Backend with **S3 Native Locking** (`use_lockfile = true`).
    * **Configuration:** Use **Partial Configuration**. The `provider.tf` must have an empty `backend "s3" {}` block.
    * **Metadata:** The `{env}/{env}.tfbackend` file MUST contain:
        ```hcl
        bucket       = "cornjacket-terraform-state"
        key          = "platform-infra-networking/{env}/terraform.tfstate"
        region       = "us-east-1"
        use_lockfile = true
        ```
        **Note:** `use_lockfile = true` is REQUIRED for S3 native locking.
* **Provider Config:** Use `default_tags` in the AWS provider. The tag keys MUST be exactly:
    | Tag Key     | Tag Value              |
    |-------------|------------------------|
    | `Project`   | `cornjacket-platform`  |
    | `ManagedBy` | `Terraform`            |
    | `Owner`     | `platform-team`        |
    | `Env`       | `dev` (or environment) |

    **Important:** The environment tag key is `Env`, NOT `Environment`.
* **Provider.tf Structure:** The `{env}/provider.tf` file MUST include:
    ```hcl
    terraform {
      required_version = ">= 1.10.0"

      backend "s3" {}

      required_providers {
        aws = {
          source  = "hashicorp/aws"
          version = ">= 5.0"
        }
      }
    }

    provider "aws" {
      region = "us-east-1"

      default_tags {
        tags = {
          Project   = "cornjacket-platform"
          ManagedBy = "Terraform"
          Owner     = "platform-team"
          Env       = "dev"  # Use literal environment name
        }
      }
    }
    ```
* **Authentication:** Do **not** hardcode an AWS profile. The system must rely on the `AWS_PROFILE` environment variable set in the shell.

## 6. Execution Todo List (Step-by-Step)

### Phase 1: Local Module Development
- [ ] Create `modules/platform-vpc/` directory.
- [ ] Implement `variables.tf` and `outputs.tf` as defined in Section 4.
- [ ] Implement `main.tf` wrapping the official AWS VPC module.
- [ ] Implement `ssm.tf` to export network IDs to the AWS Parameter Store.

### Phase 2: Environment Configuration (Dev)
- [ ] Create `dev/` directory.
- [ ] Create `dev/main.tf` that sources the local module:
    ```hcl
    module "platform_vpc" {
      source = "../modules/platform-vpc"

      environment        = "dev"
      vpc_cidr           = "10.0.0.0/16"
      azs                = ["us-east-1a", "us-east-1b"]
      enable_nat_gateway = false
    }
    ```
- [ ] Create `dev/provider.tf` with:
    - [ ] `terraform` block containing `required_version = ">= 1.10.0"`
    - [ ] `terraform` block containing `required_providers` for AWS
    - [ ] Empty `backend "s3" {}` for partial configuration
    - [ ] `provider "aws"` with `default_tags` (keys: Project, ManagedBy, Owner, Env)
- [ ] Create `dev/dev.tfbackend` with bucket, key, region, and `use_lockfile = true`.

### Phase 3: Validation & Deployment
- [ ] Verify Terraform version is >= 1.10.0.
- [ ] Run `terraform init -backend-config=dev.tfbackend`.
- [ ] Run `terraform plan` to verify architecture parity.
- [ ] Run `terraform apply` to provision the dev network.

