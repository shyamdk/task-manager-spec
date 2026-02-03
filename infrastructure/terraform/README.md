# OCI Infrastructure as Code (Terraform)

## Overview

This directory contains Terraform modules for deploying the Task Manager application to Oracle Cloud Infrastructure (OCI).

## Module Structure

```
terraform/
├── common/          # Shared networking and security resources
│   ├── vcn.tf      # Virtual Cloud Network
│   ├── subnets.tf  # Public and private subnets
│   ├── security.tf # Security lists and NSGs
│   └── outputs.tf  # Exported values
├── vm/              # OCI Compute VM deployment
│   ├── main.tf     # VM instance configuration
│   ├── variables.tf # Input variables
│   ├── outputs.tf  # Exported values
│   └── userdata.sh # Cloud-init script
└── oke/             # OCI Kubernetes Engine deployment
    ├── main.tf     # OKE cluster configuration
    ├── variables.tf # Input variables
    ├── outputs.tf  # Exported values
    └── k8s/        # Kubernetes manifests
        ├── deployment.yaml
        ├── service.yaml
        └── ingress.yaml
```

## Prerequisites

1. **OCI Account**: Active OCI tenancy
2. **OCI CLI**: Configured with credentials
3. **Terraform**: Version 1.5+ installed
4. **OCI Terraform Provider**: Automatically downloaded

## Quick Start

### 1. Configure OCI Parameters

Edit the root-level `oci-parameters.yaml` or create `terraform.tfvars`:

```hcl
# OCI Authentication
tenancy_ocid     = "ocid1.tenancy.oc1..your-tenancy-ocid"
user_ocid        = "ocid1.user.oc1..your-user-ocid"
compartment_ocid = "ocid1.compartment.oc1..your-compartment-ocid"
region           = "us-ashburn-1"
fingerprint      = "your-api-key-fingerprint"
private_key_path = "~/.oci/oci_api_key.pem"

# Application Configuration
app_name    = "task-manager"
environment = "dev"

# SSH Key
ssh_public_key = "ssh-rsa AAAAB3... your-key"
```

### 2. Deploy Common Infrastructure

```bash
cd terraform/common
terraform init
terraform plan
terraform apply
```

This creates:
- VCN (Virtual Cloud Network)
- Public and private subnets
- Internet Gateway
- NAT Gateway
- Security Lists
- Network Security Groups

### 3. Deploy to OCI VM

```bash
cd ../vm
terraform init
terraform plan -var-file=../terraform.tfvars
terraform apply -var-file=../terraform.tfvars
```

This creates:
- Compute instance
- Block volume for data persistence
- Instance with Docker and application pre-installed

### 4. Deploy to OCI OKE

```bash
cd ../oke
terraform init
terraform plan -var-file=../terraform.tfvars
terraform apply -var-file=../terraform.tfvars
```

This creates:
- OKE cluster
- Node pool
- Block volumes for persistence
- Load balancer
- Ingress controller

## OCI Resources Created

### Common Module

| Resource | Type | Purpose |
|----------|------|---------|
| VCN | `oci_core_vcn` | Virtual network |
| Public Subnet | `oci_core_subnet` | For load balancers/bastion |
| Private Subnet | `oci_core_subnet` | For application instances |
| Internet Gateway | `oci_core_internet_gateway` | Public internet access |
| NAT Gateway | `oci_core_nat_gateway` | Private subnet internet |
| Route Tables | `oci_core_route_table` | Network routing |
| Security Lists | `oci_core_security_list` | Firewall rules |

### VM Module

| Resource | Type | Purpose |
|----------|------|---------|
| Compute Instance | `oci_core_instance` | Application server |
| Block Volume | `oci_core_volume` | Data persistence |
| Volume Attachment | `oci_core_volume_attachment` | Attach volume to instance |
| Public IP (optional) | `oci_core_public_ip` | Internet access |

### OKE Module

| Resource | Type | Purpose |
|----------|------|---------|
| OKE Cluster | `oci_containerengine_cluster` | Kubernetes control plane |
| Node Pool | `oci_containerengine_node_pool` | Worker nodes |
| Block Volumes | `oci_core_volume` | Persistent storage |
| Load Balancer | `oci_load_balancer` | Traffic distribution |

## Cost Estimation

### VM Deployment (Monthly)

- **Compute** (VM.Standard.E4.Flex, 1 OCPU, 8GB): ~$30
- **Block Volume** (50 GB): ~$2.50
- **Network Traffic**: ~$5
- **Total**: ~$37.50/month

### OKE Deployment (Monthly)

- **OKE Cluster**: Free (control plane)
- **Compute Nodes** (2x VM.Standard.E4.Flex, 1 OCPU, 8GB each): ~$60
- **Load Balancer**: ~$20
- **Block Volumes** (100 GB total): ~$5
- **Network Traffic**: ~$10
- **Total**: ~$95/month

*Prices are estimates and may vary by region*

## Security Considerations

1. **IAM Policies**: Created automatically for OKE and instance principals
2. **Network Security**: Private subnets for application, public for load balancers only
3. **Encryption**: All block volumes encrypted at rest
4. **Security Lists**: Minimal required ports open
5. **Secrets**: Use OCI Vault for sensitive data (configured separately)

## Customization

### Changing Instance Shape

In `vm/terraform.tfvars`:
```hcl
instance_shape = "VM.Standard.E4.Flex"
instance_ocpus = 2
instance_memory_gb = 16
```

### Adding More OKE Nodes

In `oke/terraform.tfvars`:
```hcl
node_pool_size = 3
node_shape = "VM.Standard.E4.Flex"
```

### Custom Domain and SSL

Configure after deployment:
1. Add DNS record pointing to load balancer IP
2. Install cert-manager in OKE
3. Create Certificate resource for Let's Encrypt

## Destruction

To remove all resources:

```bash
# For VM deployment
cd vm
terraform destroy -var-file=../terraform.tfvars

# For OKE deployment
cd oke
terraform destroy -var-file=../terraform.tfvars

# Remove common infrastructure last
cd ../common
terraform destroy
```

**Warning**: This will permanently delete all resources and data.

## Troubleshooting

### Authentication Errors

```bash
# Verify OCI CLI configuration
oci iam user get --user-id <your-user-ocid>

# Test API key
oci iam region list
```

### Terraform State

State is stored locally by default. For team collaboration:

```hcl
# backend.tf
terraform {
  backend "s3" {
    bucket = "your-oci-bucket"
    key    = "task-manager/terraform.tfstate"
    region = "us-ashburn-1"
    # Configure OCI Object Storage as S3-compatible backend
  }
}
```

### Network Connectivity Issues

```bash
# Check security list rules
oci network security-list get --security-list-id <id>

# Verify subnet configuration
oci network subnet get --subnet-id <id>
```

## Support and Documentation

- [OCI Terraform Provider Documentation](https://registry.terraform.io/providers/oracle/oci/latest/docs)
- [OCI Documentation](https://docs.oracle.com/en-us/iaas/Content/home.htm)
- [Terraform Best Practices](https://www.terraform.io/docs/cloud/guides/recommended-practices/index.html)
