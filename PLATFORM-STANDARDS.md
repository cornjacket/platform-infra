# Cornjacket Platform Standards

Standards for all infrastructure code. Non-negotiable.

## Terraform Configuration

### Version Constraints
```
required_version = ">= 1.10.0"
```
Required for S3 native state locking.

### Provider Declaration
Always declare providers explicitly:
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

- Backend: S3 with native locking
- Bucket: `cornjacket-terraform-state`
- Region: `us-east-1`
- Locking: `use_lockfile = true`
- Configuration: Partial (empty backend block + .tfbackend file)

## Tagging

All resources must have these tags via provider default_tags:

| Key | Value |
|-----|-------|
| `Project` | `cornjacket-platform` |
| `ManagedBy` | `Terraform` |
| `Owner` | `platform-team` |
| `Env` | environment name |

Note: The key is `Env`, not `Environment`.

## Authentication

Use `AWS_PROFILE` environment variable. Never hardcode profiles or credentials.

## Naming

Resource names describe purpose, not type. Avoid suffixes like `-vpc`, `-sg`, `-subnet`.
