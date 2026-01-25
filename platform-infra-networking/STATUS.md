# Execution Todo List (Step-by-Step)

## Phase 1: Local Module Development
- [ ] Create `modules/platform-vpc/` directory.
- [ ] Implement `variables.tf` and `outputs.tf` as defined in Section 4.
- [ ] Implement `main.tf` wrapping the official AWS VPC module.
- [ ] Implement `ssm.tf` to export network IDs to the AWS Parameter Store.

## Phase 2: Environment Configuration (Dev)
- [ ] Create `dev/` directory.
- [ ] Create `dev/main.tf` that sources the local module.
- [ ] Create `dev/provider.tf` with the agnostic backend and provider blocks.
- [ ] Create `dev/dev.tfbackend` specifying the S3 bucket `cornjacket-terraform-state` and unique key.

## Phase 3: Validation & Deployment
- [ ] Verify Terraform version is >= 1.10.0.
- [ ] Run `terraform init -backend-config=dev.tfbackend`.
- [ ] Run `terraform plan` to verify architecture parity.
- [ ] Run `terraform apply` to provision the dev network.
