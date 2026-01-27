# Cornjacket Platform Standards

Standards for all infrastructure code. Non-negotiable.

## Terraform Configuration

### Version Constraints
The terraform block MUST include:
```
required_version = ">= 1.10.0"
```
Required for S3 native state locking. Do not omit this.

### Provider Declaration
The terraform block MUST include required_providers:
```
required_providers {
  aws = {
    source  = "hashicorp/aws"
    version = ">= 5.0"
  }
}
```

### Module Versioning
Use exact versions only. No flexible constraints.
- Correct: `version = "5.5.2"`
- Wrong: `version = "~> 5.0"`

## State Management

### Partial Configuration Pattern
State configuration MUST use partial configuration:

1. **provider.tf** contains an empty backend block:
   ```
   backend "s3" {}
   ```

2. **{env}.tfbackend** contains the actual values:
   ```
   bucket       = "cornjacket-tf-state-dev"
   key          = "platform-infra-networking/dev/terraform.tfstate"
   region       = "us-east-2"
   use_lockfile = true
   ```

3. Initialize with: `terraform init -backend-config=dev.tfbackend`

Do NOT hardcode bucket, key, or region in the backend block. Do NOT omit use_lockfile.

### State Bucket
- Bucket: `cornjacket-tf-state-{env}`
- Region: `us-east-2`

## Tagging

Tags MUST be applied via provider `default_tags`, not as module-level tags:

```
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
```

Do NOT put these tags in module `tags` arguments. Use provider default_tags only.

Note: The key is `Env`, not `Environment`. The value MUST reference `local.environment` from the `{env}.locals.tf` file.

## File Structure

Environment directories MUST contain separate files:
```
dev/
├── main.tf        # Module instantiation only
├── provider.tf    # Terraform block + provider block
├── dev.locals.tf  # Environment name definition
└── dev.tfbackend  # Backend configuration values
```

Do NOT combine provider configuration into main.tf.

## Environment Configuration

### Single Source of Truth Pattern
Each environment folder MUST define the environment name in a dedicated locals file named `{env}.locals.tf`:

```
locals {
  environment = "dev"
}
```

Reference `local.environment` in main.tf and provider.tf instead of hardcoding the environment value.

### Why This Pattern
- **Reduces duplication**: 4 manual edits → 3 when creating new environments (tfbackend values cannot use Terraform variables)
- **Naming convention**: `{env}.locals.tf` parallels `{env}.tfbackend`, making environment-specific files obvious
- **Copy-paste safety**: A file named `dev.locals.tf` in a staging folder is an obvious mistake
- **Semantically correct**: Uses locals (intrinsic values) rather than tfvars (external input)

## Authentication

Use `AWS_PROFILE` environment variable. Never hardcode profiles or credentials.

## Naming

Resource names describe purpose, not type. Avoid suffixes like `-vpc`, `-sg`, `-subnet`.
