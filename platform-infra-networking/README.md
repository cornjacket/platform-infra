# Cornjacket Platform Infrastructure - Networking

This repository manages the foundational networking layer (VPC) for the Cornjacket platform across multiple environments using Terraform.

## Prerequisites & Backend Infrastructure
Before initializing Terraform, the remote state backend must exist in the target AWS account. We use S3 for both storage and state locking.

### S3 Bucket Requirements
* **Bucket Name:** `cornjacket-terraform-state`
* **Region:** `us-east-1`
* **Versioning:** Enabled (Required for state recovery).
* **Encryption:** AES256 (SSE-S3) enabled.
* **Public Access:** Fully blocked.
* **State Locking:** This project uses **S3 Native State Locking** (Terraform 1.10+). **No DynamoDB table is required.**

### Bootstrap Commands (AWS CLI)
Run these commands once from your terminal to prepare your AWS environment:

```bash
# 1. Create the S3 bucket
aws s3api create-bucket --bucket cornjacket-terraform-state --region us-east-1

# 2. Enable versioning for state safety
aws s3api put-bucket-versioning --bucket cornjacket-terraform-state --versioning-configuration Status=Enabled

# 3. Block all public access
aws s3api put-public-access-block --bucket cornjacket-terraform-state --public-access-block-configuration "BlockPublicAcl=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"
```

## Getting Started
1. **Agent Instructions:** Refer to `SPECIFICATION.md` for the technical requirements and module architecture.
2. **Directory Context:** Navigate to an environment directory:

    cd dev/

3. **Initialization:** Use the partial configuration method to connect to the backend:

    terraform init -backend-config=dev.tfbackend

4. **Deployment:**

    terraform plan
    terraform apply

## Architecture
This project follows a wrapper-module pattern. The logic resides in `modules/platform-vpc/`, while environment-specific values are passed from the `dev/`, `staging/`, and `prod/` directories. All critical metadata (VPC IDs, Subnet IDs) is automatically exported to the **AWS Systems Manager (SSM) Parameter Store** for consumption by other services.