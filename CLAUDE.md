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

<!-- git-workspace-commits:begin -->
<!--
  Injected and refreshed by a git-workspace that tracks this repo:
  https://github.com/cornjacket/create-git-workspace

  Do not edit between the markers — the next injection overwrites this block.
  Everything OUTSIDE the markers is yours and is preserved.

  This block is deliberately a KERNEL: only the rules that would be too late if
  they loaded on demand. It is also deliberately WORKSPACE-AGNOSTIC — it is
  committed to this shared repo, and several developers may each track it from
  their own workspace. Nothing here may name one workspace, one developer, or
  one generator version, or two developers would overwrite each other's block on
  every injection.
-->
## Commit discipline

Your commits are this repo's telemetry. A workspace reconstructs what happened
here from `git log` alone and summarizes it across a whole portfolio, so a commit
that does not say what changed is work nobody can see.

1. Every commit follows this shape. `[Context]` and `[Impact]` are required on any
   non-trivial commit (a typo or pure formatting may omit them):

   ```
   <domain>(<scope>): <high-level functional summary>
   - [Context]: why this was done / what was learned
   - [Impact]: how it alters the project or system behavior
   ```

2. Title the **system change, not the files**, and write it for a reader who has
   never seen this repo — these messages are read across the whole portfolio.
   `feat(auth): let users reset a forgotten password by email`, not
   `add token TTL check to reset handler`.

3. Commit at **task granularity** — never per-prompt — and commit completed work
   **before the session ends**. Uncommitted work is invisible to the tracker.

4. Immediately after committing, print `✅ <short-hash> — <title>` on its own line.

### Daily plans do not live here

Do **not** create a `daily-plan.md` in this repo. Plans are *per-developer*
intent, so each developer keeps their own in their own workspace
(`.workspace/daily-plans/<repo>/daily-plan.md`). A shared plan file in a shared repo is
a file two people overwrite.

<!-- git-workspace-commits:end -->
