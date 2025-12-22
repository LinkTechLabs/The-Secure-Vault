

# Project Alpha: The Secure Vault
# A security-first Terraform project showcasing encrypted storage and IP-restricted compute access.
#
# What we built:
# - Encrypted S3 bucket (default SSE) with public access blocked
# - EC2 instance reachable only from your IP over SSH
# - Terraform-managed EC2 key pair sourced from your local public key
#
# What we learned:
# - Terraform resources vs. data sources (discovering AMIs, VPCs, and subnets)
# - Baseline cloud security controls (encryption-by-default, public access blocks, IP allowlisting)

# Provider
provider "aws" {
    region = "us-east-2"
}

# Secure storage
resource "aws_s3_bucket" "first_bucket" {
    bucket = var.bucket_name
}

resource "aws_s3_bucket_server_side_encryption_configuration" "first_bucket" {
    bucket = aws_s3_bucket.first_bucket.id

    rule {
        apply_server_side_encryption_by_default {
            sse_algorithm = "AES256"
        }
    }
}

resource "aws_s3_bucket_public_access_block" "first_bucket" {
    bucket = aws_s3_bucket.first_bucket.id

    block_public_acls       = true
    block_public_policy     = true
    ignore_public_acls      = true
    restrict_public_buckets = true
}

# Inputs
variable "bucket_name" {
    type = string
}

variable "my_ip_cidr" {
    type = string
}

variable "key_name" {
    type = string
}

variable "public_key_path" {
    type = string
}

# Key pair
resource "aws_key_pair" "ec2" {
    key_name   = var.key_name
    public_key = file(pathexpand(var.public_key_path))
}

# Environment discovery
data "aws_vpc" "default" {
    default = true
}

data "aws_availability_zones" "available" {
    state = "available"
}

data "aws_subnet" "default" {
    vpc_id            = data.aws_vpc.default.id
    availability_zone = data.aws_availability_zones.available.names[0]
    default_for_az    = true
}

data "aws_ami" "al2023" {
    most_recent = true
    owners      = ["amazon"]

    filter {
        name   = "name"
        values = ["al2023-ami-2023.*-x86_64"]
    }

    filter {
        name   = "virtualization-type"
        values = ["hvm"]
    }

    filter {
        name   = "root-device-type"
        values = ["ebs"]
    }
}

# Network controls
resource "aws_security_group" "ec2_ssh_from_my_ip" {
    name_prefix = "ssh-from-my-ip-"
    vpc_id      = data.aws_vpc.default.id

    ingress {
        description = "SSH from my IP"
        from_port   = 22
        to_port     = 22
        protocol    = "tcp"
        cidr_blocks = [var.my_ip_cidr]
    }

    egress {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}

# Compute
resource "aws_instance" "restricted_ec2" {
    ami                         = data.aws_ami.al2023.id
    instance_type               = "t3.micro"
    subnet_id                   = data.aws_subnet.default.id
    vpc_security_group_ids      = [aws_security_group.ec2_ssh_from_my_ip.id]
    associate_public_ip_address = true
    key_name                    = aws_key_pair.ec2.key_name
}

# Outputs
output "ec2_public_ip" {
    value = aws_instance.restricted_ec2.public_ip
}

output "s3_bucket_name" {
    value = aws_s3_bucket.first_bucket.bucket
}

# This is your first Terraform resource - an S3 bucket
# resource = "aws_s3_bucket"
# identifier = "first_bucket"

# The resource above creates an S3 bucket named "menelik-first-bucket"

# To apply these changes, run:
# terraform init
# terraform plan
# terraform apply

# After running terraform apply, you can verify the bucket was created by running:
# terraform show

# Remember to run 'terraform destroy' when you're done to clean up resources.

# For more information, check the Terraform documentation:
# https://developer.hashicorp.com/terraform/docs
# https://learn.hashicorp.com/terraform
# https://www.terraform.io/docs

# Happy coding with Terraform! 🚀