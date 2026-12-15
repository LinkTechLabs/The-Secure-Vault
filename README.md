# The Secure Vault: VPC Segmentation & Bastion Architecture

**Problem.** The default way to stand up a server on AWS (default VPC, public IP, SSH open to the world, an unencrypted bucket beside it) leaves the workload one leaked key or one bad rule away from the internet.

**Approach.** One Terraform stack that builds the isolation in from the first apply: a custom VPC with a public and a private subnet, a bastion in the public subnet that accepts SSH only from one `/32`, a workload instance in the private subnet with no public IP that accepts SSH only from the bastion's security group, a NAT gateway for outbound patching, and an S3 bucket with AES-256 default encryption and every public-access block on.

**Result.** `terraform apply` produces an environment where the private instance cannot be reached from the internet at all, the only way in is one IP through one host, and the bucket cannot be made public by an ACL or policy mistake. `terraform destroy` removes all of it. Checks to run after the apply are under Security Verification below.

## 🏗️ Architecture Overview

This project deploys a **custom VPC with strict network segmentation**:

### 📐 Architecture Diagram

![Architecture](./diagram.png)

### Infrastructure Components

- **Custom VPC** (10.0.0.0/16) with complete network isolation
- **Public Subnet** (10.0.1.0/24):
  - Internet Gateway for outbound internet access
  - Bastion host with SSH access restricted to your IP only
- **Private Subnet** (10.0.2.0/24):
  - NAT Gateway for outbound internet (updates, patches)
  - Private EC2 instance with no direct internet exposure
- **S3 Bucket** with AES256 encryption and public access blocked
- **Separate Security Groups** implementing least-privilege access

### Security Features

- **Network Segmentation**: Public and private subnets completely isolated
- **Bastion-Only Access**: Private instances accessible only via bastion host
- **IP Allowlisting**: SSH restricted to your specific IP address
- **Encryption-at-Rest**: S3 bucket with default AES256 encryption
- **Public Access Prevention**: S3 bucket blocks all public access
- **Security Group Separation**: Dedicated SGs for bastion and private instances

## 🎯 Security Posture

✅ **Zero Direct Internet Access** to private workloads  
✅ **Principle of Least Privilege** enforced through security groups  
✅ **Infrastructure as Code** for repeatable, auditable deployments  
✅ **Encryption by Default** for all data at rest  
✅ **Network Isolation** preventing lateral movement  

## 🚀 Quick Start

1. **Copy variables file**:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

2. **Configure variables** in `terraform.tfvars`:
   - `bucket_name` (globally unique)
   - `my_ip_cidr` (your public IP with `/32`)
   - `key_name` (AWS key pair name)
   - `public_key_path` (path to your `*.pub` file)

3. **Deploy infrastructure**:
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

4. **Access your infrastructure** (ProxyJump keeps the private key on your machine; never copy it to the bastion):
   ```bash
   # SSH to the bastion host
   ssh -i ~/.ssh/id_rsa ec2-user@$(terraform output -raw bastion_public_ip)

   # SSH to the private instance through the bastion (load the key into ssh-agent
   # first, because -i is not passed on to the jump hop)
   ssh-add ~/.ssh/id_rsa
   ssh -J ec2-user@$(terraform output -raw bastion_public_ip) \
       ec2-user@$(terraform output -raw private_instance_public_ip)
   ```

## 📋 Outputs

- `bastion_public_ip`: Public IP for SSH access via bastion host
- `private_instance_public_ip`: the private instance's **private** IP (the output name is historical; reach it through the bastion)
- `s3_bucket_name`: Encrypted S3 bucket name

## 🔧 What We Learned

### Advanced Terraform Concepts
- **Custom VPC Creation** with complete networking components
- **Route Tables** for public and private subnet routing
- **NAT Gateway** deployment for private subnet internet access
- **Security Group References** for inter-instance communication
- **Resource Dependencies** and lifecycle management

### AWS Security Best Practices
- **Network Segmentation** using public/private subnets
- **Bastion Architecture** for secure private instance access
- **Security Group Separation** for attack surface reduction
- **Infrastructure as Code** security principles
- **AWS Key Pair Management** with Terraform

### Troubleshooting Skills
- **Security Group Dependency Resolution** during infrastructure changes
- **SSH Key Management** across multiple instances
- **Network Connectivity Debugging** in VPC environments
- **Resource Recreation** strategies for configuration changes

## 🛡️ Security Verification

### Test Your Security Posture
1. **Direct Private Instance Access** (should fail):
   ```bash
   ssh -i ~/.ssh/id_rsa ec2-user@<private_instance_public_ip>
   # Expected: Connection timeout
   ```

2. **Bastion Access** (should succeed):
   ```bash
   ssh -i ~/.ssh/id_rsa ec2-user@<bastion_public_ip>
   # Expected: Successful login
   ```

3. **Private-to-Private Access** (should succeed):
   ```bash
   # From bastion:
   ssh -i ~/.ssh/id_rsa ec2-user@<private_instance_private_ip>
   # Expected: Successful login
   ```

## 🧹 Cleanup

Destroy all resources when finished:
```bash
terraform destroy
```

## 🏦 Fintech Cloud Architecture Relevance

This project demonstrates **foundational patterns for secure, scalable fintech infrastructure** that directly aligns with enterprise cloud architecture requirements in the financial services sector.

### 🎯 **Core Fintech Architecture Principles**

#### **Security First Design**
- **Zero Trust Network**: No direct internet access to sensitive workloads
- **Defense in Depth**: Multiple layers of security (VPC, SGs, Bastion)
- **Regulatory Compliance**: Encryption, audit trails, and access controls
- **Data Protection**: Private workloads isolated from public networks

#### **Scalability Patterns**
- **Modular Design**: Separate tiers (web/app/data) for independent scaling
- **Network Segmentation**: Enables horizontal scaling within security zones
- **Infrastructure as Code**: Repeatable deployments across environments
- **Resource Isolation**: Prevents noisy neighbor problems in multi-tenant systems

#### **Resilience & High Availability**
- **Multiple Availability Zones**: Foundation for disaster recovery
- **Infrastructure Automation**: Reduces human error and recovery time
- **Stateless Architecture**: Enables rapid replacement and scaling
- **Monitoring Ready**: Network isolation facilitates observability

#### **Low Latency Optimization**
- **Strategic Placement**: Private subnets reduce network hops for internal traffic
- **NAT Gateway Efficiency**: Optimized outbound connectivity for updates
- **Security Group Efficiency**: Minimal rule processing for approved traffic
- **Network Path Optimization**: Direct bastion-to-private communication

### 🚀 **Production Evolution Path**

This architecture serves as the **secure foundation** for advanced fintech patterns:

```mermaid
graph TD
    A[Current: Secure VPC Foundation] --> B[Phase 1: Multi-AZ HA]
    B --> C[Phase 2: Auto Scaling Groups]
    C --> D[Phase 3: Load Balancing]
    D --> E[Phase 4: Container Orchestration]
    E --> F[Phase 5: Microservices & Service Mesh]
    F --> G[Phase 6: Event-Driven Architecture]
```

### 💼 **Cloud Architect Career Alignment**

#### **Technical Skills Demonstrated**
- **Network Architecture**: VPC design, routing, security groups
- **Security Engineering**: Zero trust, encryption, access controls
- **Infrastructure Automation**: Terraform best practices, IaC patterns
- **Systems Design**: Scalable, resilient architecture patterns

#### **Business Impact**
- **Risk Mitigation**: Security-first approach reduces breach potential
- **Cost Optimization**: Right-sized resources with scaling capabilities
- **Compliance Ready**: Architecture supports regulatory requirements
- **Operational Excellence**: Automated, repeatable deployments

#### **Industry Relevance**
- **Financial Services**: Meets stringent security and compliance needs
- **Healthcare**: HIPAA-ready network segmentation
- **Enterprise**: Scalable patterns for large organizations
- **Startups**: Foundation for growth without architectural rewrites

### 📊 **Performance & Compliance Metrics**

This architecture enables key fintech requirements:

| Requirement | Implementation | Business Value |
|-------------|----------------|----------------|
| **Data Protection** | Private subnets, encryption | Regulatory compliance |
| **Audit Trail** | Infrastructure as Code | Compliance reporting |
| **Scalability** | Modular VPC design | Cost-effective growth |
| **Low Latency** | Optimized network paths | Trading system performance |
| **High Availability** | Multi-AZ ready foundation | Business continuity |

## 📈 Future Enhancements

- **AWS SSM Session Manager** for keyless bastion access
- **Remote Backend** (S3 + DynamoDB) for state management
- **VPC Flow Logs** for network monitoring
- **IAM Roles** instead of key-based authentication
- **Application Load Balancer** for high availability
- **Auto Scaling Groups** for elastic workloads
