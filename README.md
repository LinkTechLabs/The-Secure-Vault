# Project Alpha: The Secure Vault

A small, security-first Terraform project for a fintech / cloud security / automation portfolio.

## What we built

This repo deploys:

- An **S3 bucket** configured for:
  - **Default server-side encryption** (SSE-S3 / `AES256`)
  - **Public access blocked** (account-level style controls applied at the bucket)
- An **EC2 instance** in the **default VPC** with:
  - A **security group** that only allows **SSH (22) inbound from your single IP** (`/32`)
  - An **AWS EC2 key pair** created/managed by Terraform from your **local public key**

## Why it matters (security posture)

- **Encryption-at-rest by default** for S3 objects.
- **Prevents accidental public exposure** of the bucket via the public access block.
- **Least-privilege network access** to EC2: only your IP can reach SSH.
- **Infrastructure as Code**: repeatable, reviewable, and automatable.

## Prerequisites

- Terraform installed (recommended: Terraform `>= 1.5`)
- AWS credentials configured (one of):
  - `aws configure` (local dev)
  - Environment variables (CI)
  - AWS SSO / other credential sources supported by the AWS SDK
- An existing SSH keypair on your machine (or create one)

## Quick start

1) Copy the example variables file:

```bash
cp terraform.tfvars.example terraform.tfvars
```

2) Edit `terraform.tfvars` with:

- `bucket_name` (must be globally unique)
- `my_ip_cidr` (your public IP with `/32`)
- `key_name` (name to create in AWS)
- `public_key_path` (path to your `*.pub` file)

3) Deploy:

```bash
terraform init
terraform plan
terraform apply
```

4) SSH to the instance:

```bash
ssh -i <path-to-private-key> ec2-user@$(terraform output -raw ec2_public_ip)
```

## What we learned

- How to **secure an S3 bucket** baseline using:
  - default server-side encryption
  - public access blocks
- How to use Terraform **data sources** to discover:
  - default VPC
  - a default subnet
  - latest Amazon Linux AMI
- How to implement **IP allowlisting** with security groups (`/32` for a single address).
- How to create and manage an **EC2 key pair** in AWS using Terraform with a local public key.

## Repo hygiene / safety

This repo includes a `.gitignore` that prevents committing sensitive or environment-specific files such as:

- Terraform state (`*.tfstate`) and `.terraform/`
- `terraform.tfvars`
- Private keys (`*.pem`, `id_rsa`, etc.)

## Cleanup

To destroy everything created by this project:

```bash
terraform destroy
```

## Notes / next hardening steps (future work)

- Add an S3 bucket policy to **deny non-TLS** requests and **deny unencrypted PUTs**.
- Use a **remote backend** (e.g., S3 + DynamoDB locking) instead of local state.
- Move EC2 into a private subnet and require access via a bastion or SSM Session Manager.
