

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

# Network
resource "aws_vpc" "default" {
    cidr_block = "10.0.0.0/16"
}

resource "aws_subnet" "public_subnet" {
    vpc_id            = aws_vpc.default.id
    availability_zone = data.aws_availability_zones.available.names[0]
    cidr_block        = "10.0.1.0/24"
}

resource "aws_subnet" "private_subnet" {
    vpc_id            = aws_vpc.default.id
    availability_zone = data.aws_availability_zones.available.names[0]
    cidr_block        = "10.0.2.0/24"
}

resource "aws_route_table" "public" {
    vpc_id = aws_vpc.default.id
    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.igw.id
    }
}

resource "aws_route_table" "private" {
    vpc_id = aws_vpc.default.id
    route {
        cidr_block = "0.0.0.0/0"
        nat_gateway_id = aws_nat_gateway.nat.id
    }
}

resource "aws_route_table_association" "public" {
    subnet_id      = aws_subnet.public_subnet.id
    route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private" {
    subnet_id      = aws_subnet.private_subnet.id
    route_table_id = aws_route_table.private.id
}

resource "aws_nat_gateway" "nat" {
    allocation_id = aws_eip.nat.id
    subnet_id     = aws_subnet.public_subnet.id
}

resource "aws_eip" "nat" {
    domain = "vpc"
}

resource "aws_internet_gateway" "igw" {
    vpc_id = aws_vpc.default.id
}


# Network controls
# Bastion Security Group - allows SSH from your IP
resource "aws_security_group" "bastion" {
    name_prefix = "bastion-ssh-"
    vpc_id      = aws_vpc.default.id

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

# Private Instance Security Group - allows SSH only from bastion
resource "aws_security_group" "private_instance" {
    name_prefix = "private-ssh-"
    vpc_id      = aws_vpc.default.id

    ingress {
        description = "SSH from bastion only"
        from_port   = 22
        to_port     = 22
        protocol    = "tcp"
        security_groups = [aws_security_group.bastion.id]
    }

    egress {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}

# Compute
resource "aws_instance" "bastion" {
    ami = data.aws_ami.al2023.id
    instance_type = "t3.micro"
    subnet_id = aws_subnet.public_subnet.id
    vpc_security_group_ids = [aws_security_group.bastion.id]
    key_name = aws_key_pair.ec2.key_name
    associate_public_ip_address = true
}

resource "aws_instance" "restricted_ec2" {
    ami                         = data.aws_ami.al2023.id
    instance_type               = "t3.micro"
    subnet_id                   = aws_subnet.private_subnet.id
    vpc_security_group_ids      = [aws_security_group.private_instance.id]
    key_name                    = aws_key_pair.ec2.key_name
}


# Outputs
output "bastion_public_ip" {
    value = aws_instance.bastion.public_ip
    description = "Public IP for SSH access via bastion host"
}

output "private_instance_public_ip" {
    value = aws_instance.restricted_ec2.private_ip
    description = "Private instance (not directly accessible - use bastion)"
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