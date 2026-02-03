#!/bin/bash
# SpecKit Workflow: Export
# Creates distributable SDD bundle with OCI parameter templates

set -e

BUNDLE_NAME="task-manager-sdd-bundle"
EXPORT_DIR="./export"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BUNDLE_PATH="${EXPORT_DIR}/${BUNDLE_NAME}_${TIMESTAMP}"

echo "📦 Creating distributable SDD bundle..."
echo ""

# Create export directory
mkdir -p "$BUNDLE_PATH"

# Copy specification files
echo "Copying specifications..."
cp -r spec "$BUNDLE_PATH/"
cp -r contracts "$BUNDLE_PATH/"
cp -r decisions "$BUNDLE_PATH/"
cp -r .speckit "$BUNDLE_PATH/"

# Copy infrastructure
if [ -d "infrastructure" ]; then
    echo "Copying infrastructure definitions..."
    cp -r infrastructure "$BUNDLE_PATH/"
fi

# Copy deployment configs
if [ -d "deployments" ]; then
    echo "Copying deployment configurations..."
    cp -r deployments "$BUNDLE_PATH/"
fi

# Copy documentation
echo "Copying documentation..."
cp README.md "$BUNDLE_PATH/" 2>/dev/null || true
cp DEPLOYMENT_GUIDE.md "$BUNDLE_PATH/" 2>/dev/null || true

# Create parameter template
echo "Creating OCI parameter template..."
cat > "$BUNDLE_PATH/oci-parameters.yaml" << 'EOF'
# OCI Configuration Parameters
# Fill in these values before running terraform or deployment scripts

oci:
  # Your OCI Tenancy OCID
  tenancy_ocid: "ocid1.tenancy.oc1..<replace-with-your-tenancy-ocid>"

  # Your OCI User OCID
  user_ocid: "ocid1.user.oc1..<replace-with-your-user-ocid>"

  # Your OCI Compartment OCID (where resources will be created)
  compartment_ocid: "ocid1.compartment.oc1..<replace-with-your-compartment-ocid>"

  # OCI Region (e.g., us-ashburn-1, us-phoenix-1)
  region: "us-ashburn-1"

  # Your API Key Fingerprint
  api_fingerprint: "<replace-with-your-api-fingerprint>"

  # Path to your private key file
  private_key_path: "~/.oci/oci_api_key.pem"

application:
  # Application name (will be used for resource naming)
  app_name: "task-manager"

  # Environment name (dev, staging, prod)
  environment: "dev"

compute:
  # VM Instance shape for OCI Compute deployment
  instance_shape: "VM.Standard.E4.Flex"
  instance_ocpus: 1
  instance_memory_gb: 8

  # SSH public key for instance access
  ssh_public_key: "<replace-with-your-ssh-public-key>"

kubernetes:
  # OKE cluster configuration
  k8s_version: "v1.28.2"
  node_count: 2
  node_shape: "VM.Standard.E4.Flex"
  node_ocpus: 1
  node_memory_gb: 8

network:
  # VCN CIDR block
  vcn_cidr: "10.0.0.0/16"

  # Public subnet CIDR
  public_subnet_cidr: "10.0.1.0/24"

  # Private subnet CIDR
  private_subnet_cidr: "10.0.2.0/24"
EOF

# Create usage instructions
cat > "$BUNDLE_PATH/GETTING_STARTED.md" << 'EOF'
# Getting Started with Task Manager SDD

This bundle contains the complete System Design Document (SDD) for the Task Management system.

## Prerequisites

- Python 3.9+
- Terraform 1.5+
- OCI CLI configured (for OCI deployments)
- Docker and Docker Compose (for local deployment)

## Quick Start

### 1. Configure OCI Parameters

Edit `oci-parameters.yaml` and fill in your OCI credentials and preferences:

```bash
# Edit with your favorite editor
vim oci-parameters.yaml
```

### 2. Validate Specifications

```bash
chmod +x .speckit/workflows/*.sh
./.speckit/workflows/validate.sh
```

### 3. Plan Implementation

```bash
./.speckit/workflows/plan.sh
```

### 4. Choose Your Deployment

#### Local Development
```bash
cd deployments/local
docker-compose up
```

#### OCI VM Deployment
```bash
cd infrastructure/terraform/vm
terraform init
terraform plan -var-file=../../../oci-parameters.yaml
terraform apply
```

#### OCI OKE Deployment
```bash
cd infrastructure/terraform/oke
terraform init
terraform plan -var-file=../../../oci-parameters.yaml
terraform apply
```

## Directory Structure

- `spec/` - System specifications and design documents
- `contracts/` - API contracts and schemas
- `decisions/` - Architecture Decision Records (ADRs)
- `infrastructure/` - Infrastructure as Code (Terraform)
- `deployments/` - Deployment configurations
- `.speckit/` - SpecKit automation workflows

## Next Steps

1. Review specifications in `spec/` directory
2. Customize OCI parameters for your environment
3. Run validation to ensure everything is correct
4. Deploy to your chosen target environment

For detailed deployment instructions, see `DEPLOYMENT_GUIDE.md`.
EOF

# Create archive
echo ""
echo "Creating archive..."
cd "$EXPORT_DIR"
tar -czf "${BUNDLE_NAME}_${TIMESTAMP}.tar.gz" "$(basename $BUNDLE_PATH)"
cd - > /dev/null

echo ""
echo "✅ Export complete!"
echo ""
echo "Bundle location: ${BUNDLE_PATH}.tar.gz"
echo ""
echo "To share this SDD:"
echo "  1. Send the .tar.gz file to others"
echo "  2. They extract it: tar -xzf ${BUNDLE_NAME}_${TIMESTAMP}.tar.gz"
echo "  3. They edit oci-parameters.yaml with their OCI details"
echo "  4. They run .speckit/workflows/plan.sh to review the implementation"
echo "  5. They deploy using the appropriate deployment method"
