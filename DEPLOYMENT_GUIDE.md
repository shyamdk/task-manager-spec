# Task Manager Deployment Guide

This guide provides step-by-step instructions for deploying the Task Manager application across different environments.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Local Deployment](#local-deployment)
3. [OCI VM Deployment](#oci-vm-deployment)
4. [OCI OKE Deployment](#oci-oke-deployment)
5. [Post-Deployment Configuration](#post-deployment-configuration)
6. [Troubleshooting](#troubleshooting)

## Prerequisites

### All Deployments

- Git (for cloning the repository)
- Text editor for configuration files

### Local Deployment

- Docker 20.10+ and Docker Compose 2.0+
- Python 3.9+ (optional, for direct execution)

### OCI Deployments

- OCI Account with appropriate permissions
- OCI CLI installed and configured
- Terraform 1.5+ installed
- SSH key pair generated

### OCI IAM Setup

1. **Create OCI User** (if not exists)
```bash
oci iam user create \
  --name task-manager-user \
  --description "User for Task Manager application"
```

2. **Generate API Key**
```bash
# Generate key pair
openssl genrsa -out ~/.oci/oci_api_key.pem 2048
openssl rsa -pubout -in ~/.oci/oci_api_key.pem -out ~/.oci/oci_api_key_public.pem

# Upload public key to OCI
oci iam user api-key upload \
  --user-id <user-ocid> \
  --key-file ~/.oci/oci_api_key_public.pem
```

3. **Create IAM Groups**
```bash
# Create users group
oci iam group create \
  --name TaskManagerUsers \
  --description "Task Manager application users"

# Create admin group
oci iam group create \
  --name Administrators \
  --description "Task Manager administrators"
```

4. **Create IAM Policies**
```bash
oci iam policy create \
  --compartment-id <compartment-ocid> \
  --name task-manager-policy \
  --description "Policy for Task Manager" \
  --statements '[
    "Allow group TaskManagerUsers to use instances in compartment <compartment-name>",
    "Allow group Administrators to manage all-resources in compartment <compartment-name>"
  ]'
```

## Local Deployment

### Using Docker Compose

1. **Clone the repository**
```bash
git clone <repository-url>
cd task-manager-spec
```

2. **Create local configuration**
```bash
# Create deployments directory
mkdir -p deployments/local

# Create docker-compose.yml
cat > deployments/local/docker-compose.yml <<'EOF'
version: '3.8'

services:
  backend:
    build: ../../backend
    ports:
      - "8000:8000"
    environment:
      - AUTH_MODE=local
      - DATABASE_URL=sqlite:///./data/tasks.db
      - ALLOWED_ORIGINS=http://localhost:8501
    volumes:
      - ./data:/app/data
    restart: unless-stopped

  frontend:
    build: ../../frontend
    ports:
      - "8501:8501"
    environment:
      - API_BASE_URL=http://backend:8000/api/v1
      - AUTH_MODE=local
      - PAGE_TITLE=Task Manager (Local)
    restart: unless-stopped
    depends_on:
      - backend

volumes:
  data:
EOF
```

3. **Start the application**
```bash
cd deployments/local
docker-compose up -d
```

4. **Access the application**
- Frontend: http://localhost:8501
- Backend API: http://localhost:8000/api/v1
- API Docs: http://localhost:8000/docs

5. **Login with mock users**
- Username: `john`, `jane`, or `admin`
- No password required in local mode

### Direct Python Execution (Development)

1. **Backend setup**
```bash
cd backend
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt

# Set environment variables
export AUTH_MODE=local
export DATABASE_URL=sqlite:///./data/tasks.db

# Run database migrations
alembic upgrade head

# Start FastAPI
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

2. **Frontend setup** (in a new terminal)
```bash
cd frontend
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt

# Set environment variables
export API_BASE_URL=http://localhost:8000/api/v1
export AUTH_MODE=local

# Start Streamlit
streamlit run app.py
```

## OCI VM Deployment

### Step 1: Configure OCI Parameters

Create `terraform.tfvars`:

```hcl
# OCI Authentication
tenancy_ocid     = "ocid1.tenancy.oc1..your-tenancy-ocid"
user_ocid        = "ocid1.user.oc1..your-user-ocid"
compartment_ocid = "ocid1.compartment.oc1..your-compartment-ocid"
region           = "us-ashburn-1"
fingerprint      = "ab:cd:ef:12:34:56:78:90:ab:cd:ef:12:34:56:78:90"
private_key_path = "~/.oci/oci_api_key.pem"

# Application Configuration
app_name    = "task-manager"
environment = "prod"

# Compute Configuration
instance_shape     = "VM.Standard.E4.Flex"
instance_ocpus     = 1
instance_memory_gb = 8

# SSH Key (paste your public key)
ssh_public_key = "ssh-rsa AAAAB3NzaC... your-email@example.com"

# Data Volume
data_volume_size_gb = 50
```

### Step 2: Deploy Common Infrastructure

```bash
cd infrastructure/terraform/common
terraform init
terraform plan
terraform apply
```

This creates the VCN, subnets, gateways, and security configurations.

### Step 3: Deploy VM Instance

```bash
cd ../vm
terraform init
terraform plan -var-file=../../terraform.tfvars
terraform apply -var-file=../../terraform.tfvars
```

### Step 4: Build and Push Docker Images

```bash
# Build backend image
cd backend
docker build -t task-manager-backend:latest .

# Build frontend image
cd ../frontend
docker build -t task-manager-frontend:latest .

# Save images and transfer to VM
docker save task-manager-backend:latest | gzip > backend.tar.gz
docker save task-manager-frontend:latest | gzip > frontend.tar.gz

# Copy to VM (via bastion or direct if public IP)
scp -i ~/.ssh/id_rsa backend.tar.gz ubuntu@<vm-ip>:/opt/task-manager/
scp -i ~/.ssh/id_rsa frontend.tar.gz ubuntu@<vm-ip>:/opt/task-manager/
```

### Step 5: Load Images and Start Application

```bash
# SSH to VM
ssh -i ~/.ssh/id_rsa ubuntu@<vm-ip>

# Load images
cd /opt/task-manager
docker load < backend.tar.gz
docker load < frontend.tar.gz

# Start application
sudo systemctl start task-manager
sudo systemctl status task-manager
```

### Step 6: Configure Load Balancer (Optional)

If you want HTTPS access, create an OCI Load Balancer:

```bash
# Create load balancer via OCI Console or CLI
oci lb load-balancer create \
  --compartment-id <compartment-ocid> \
  --display-name task-manager-lb \
  --shape-name flexible \
  --subnet-ids '["<public-subnet-ocid>"]' \
  --is-private false
```

## OCI OKE Deployment

> **Note**: OKE (Oracle Kubernetes Engine) Terraform module is planned for future implementation. The instructions below provide the manual steps to deploy to OKE. For now, use the [OCI VM deployment](#oci-vm-deployment) which is fully supported with Terraform.

### Step 1: Create OKE Cluster (Manual)

You can create an OKE cluster via OCI Console or CLI:

```bash
# Create OKE cluster via OCI CLI
oci ce cluster create \
  --compartment-id <compartment-ocid> \
  --name task-manager-cluster \
  --vcn-id <vcn-id-from-common-module> \
  --kubernetes-version v1.28.2

# Or use the OCI Console to create the cluster
# Reference the VCN created by the common Terraform module
```

### Step 2: Configure kubectl

```bash
# Get kubeconfig
mkdir -p ~/.kube
oci ce cluster create-kubeconfig \
  --cluster-id <cluster-ocid> \
  --file ~/.kube/config \
  --region <region> \
  --token-version 2.0.0

# Test connection
kubectl get nodes
```

### Step 3: Create Container Registry Repository

```bash
# Create OCIR repository
oci artifacts container repository create \
  --compartment-id <compartment-ocid> \
  --display-name task-manager
```

### Step 4: Build and Push Images to OCIR

```bash
# Login to OCIR
docker login <region-key>.ocir.io \
  -u <tenancy-namespace>/<username> \
  -p '<auth-token>'

# Tag and push backend
docker tag task-manager-backend:latest \
  <region-key>.ocir.io/<tenancy-namespace>/task-manager/backend:latest
docker push <region-key>.ocir.io/<tenancy-namespace>/task-manager/backend:latest

# Tag and push frontend
docker tag task-manager-frontend:latest \
  <region-key>.ocir.io/<tenancy-namespace>/task-manager/frontend:latest
docker push <region-key>.ocir.io/<tenancy-namespace>/task-manager/frontend:latest
```

### Step 5: Deploy to Kubernetes

```bash
# Create namespace
kubectl create namespace task-manager

# Create secret for OCIR
kubectl create secret docker-registry ocir-secret \
  --docker-server=<region-key>.ocir.io \
  --docker-username='<tenancy-namespace>/<username>' \
  --docker-password='<auth-token>' \
  --namespace=task-manager

# Apply Kubernetes manifests
kubectl apply -f infrastructure/terraform/oke/k8s/ -n task-manager

# Check deployment status
kubectl get pods -n task-manager
kubectl get services -n task-manager
```

### Step 6: Access Application

```bash
# Get load balancer IP
kubectl get service task-manager-frontend -n task-manager

# Access via Load Balancer IP
# Frontend: http://<lb-ip>:8501
# Backend: http://<lb-ip>:8000
```

## Post-Deployment Configuration

### 1. SSL/TLS Certificate

For production deployments, configure HTTPS:

**Using Let's Encrypt (OKE):**

```bash
# Install cert-manager
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.13.0/cert-manager.yaml

# Create ClusterIssuer
kubectl apply -f - <<EOF
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: your-email@example.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          class: nginx
EOF

# Update ingress with TLS
kubectl apply -f infrastructure/terraform/oke/k8s/ingress-tls.yaml
```

**Using OCI Certificates (VM/OKE):**

```bash
# Create certificate in OCI Certificates service
# Then configure load balancer to use the certificate
```

### 2. DNS Configuration

Point your domain to the load balancer:

```bash
# Get load balancer IP
OCI_LB_IP=$(kubectl get service task-manager-lb -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

# Add DNS A record
# tasks.yourdomain.com -> $OCI_LB_IP
```

### 3. Monitoring and Logging

**Enable OCI Monitoring:**

```bash
# Configure agent on VMs
sudo systemctl enable unified-monitoring-agent
sudo systemctl start unified-monitoring-agent
```

**Enable OCI Logging:**

```bash
# Create log group
oci logging log-group create \
  --compartment-id <compartment-ocid> \
  --display-name task-manager-logs
```

### 4. Backup Configuration

**SQLite Backups (VM):**

Create cron job for automated backups:

```bash
# Edit crontab
crontab -e

# Add backup job (daily at 2 AM)
0 2 * * * sqlite3 /opt/task-manager/data/tasks.db ".backup /backups/tasks_$(date +\%Y\%m\%d).db"

# Upload to Object Storage
0 3 * * * oci os object put --bucket-name task-manager-backups --file /backups/tasks_$(date +\%Y\%m\%d).db
```

**Volume Backups (OCI):**

```bash
# Create backup policy
oci bv volume-backup-policy create \
  --compartment-id <compartment-ocid> \
  --display-name task-manager-backup-policy \
  --schedules '[{
    "backupType": "INCREMENTAL",
    "period": "ONE_DAY",
    "retentionSeconds": 2592000
  }]'
```

## Troubleshooting

### Application Won't Start

```bash
# Check Docker containers (Local/VM)
docker ps -a
docker logs task-manager-backend
docker logs task-manager-frontend

# Check Kubernetes pods (OKE)
kubectl get pods -n task-manager
kubectl describe pod <pod-name> -n task-manager
kubectl logs <pod-name> -n task-manager
```

### Database Connection Issues

```bash
# Verify database file exists and has correct permissions
ls -la /opt/task-manager/data/tasks.db
chmod 644 /opt/task-manager/data/tasks.db

# Check SQLite
sqlite3 /opt/task-manager/data/tasks.db "SELECT count(*) FROM tasks;"
```

### Authentication Failures

**Local Mode:**
- Verify AUTH_MODE=local in environment
- Check token format: `Bearer mock:<username>`

**OCI Mode:**
- Verify OCI CLI is configured: `oci iam user get --user-id <user-ocid>`
- Check API key fingerprint matches
- Verify IAM policies are configured correctly

### Network Connectivity Issues

```bash
# Test from within pod/container
kubectl exec -it <pod-name> -n task-manager -- curl http://backend:8000/api/v1/health

# Check security lists
oci network security-list get --security-list-id <id>

# Check NSG rules
oci network nsg-security-rule list --nsg-id <id>
```

### Performance Issues

```bash
# Check resource usage (VM)
top
df -h
free -m

# Check Kubernetes resources (OKE)
kubectl top nodes
kubectl top pods -n task-manager

# Review SQLite performance
sqlite3 /opt/task-manager/data/tasks.db "PRAGMA optimize;"
```

## Rollback Procedures

### VM Deployment

```bash
# Stop application
sudo systemctl stop task-manager

# Restore from backup
sudo cp /backups/tasks_YYYYMMDD.db /opt/task-manager/data/tasks.db

# Restart
sudo systemctl start task-manager
```

### OKE Deployment

```bash
# Rollback deployment
kubectl rollout undo deployment/task-manager-backend -n task-manager
kubectl rollout undo deployment/task-manager-frontend -n task-manager

# Or rollback to specific revision
kubectl rollout history deployment/task-manager-backend -n task-manager
kubectl rollout undo deployment/task-manager-backend --to-revision=2 -n task-manager
```

### Infrastructure Rollback

```bash
# Terraform destroy specific resources
cd infrastructure/terraform/vm
terraform destroy -target=oci_core_instance.app

# Or destroy everything
terraform destroy
```

## Maintenance

### Update Application

**VM Deployment:**
```bash
# Build new images
docker build -t task-manager-backend:latest .
docker build -t task-manager-frontend:latest .

# Copy to VM and load
# ... (same process as deployment)

# Restart services
sudo systemctl restart task-manager
```

**OKE Deployment:**
```bash
# Build and push new images with version tag
docker tag task-manager-backend:latest <registry>/backend:v1.1.0
docker push <registry>/backend:v1.1.0

# Update deployment
kubectl set image deployment/task-manager-backend \
  backend=<registry>/backend:v1.1.0 \
  -n task-manager

# Check rollout status
kubectl rollout status deployment/task-manager-backend -n task-manager
```

### Scale Application (OKE Only)

```bash
# Scale backend
kubectl scale deployment/task-manager-backend --replicas=3 -n task-manager

# Scale frontend
kubectl scale deployment/task-manager-frontend --replicas=2 -n task-manager

# Auto-scaling
kubectl autoscale deployment/task-manager-backend \
  --min=2 --max=5 --cpu-percent=70 \
  -n task-manager
```

## Security Checklist

- [ ] OCI IAM policies configured correctly
- [ ] SSH keys secured and backed up
- [ ] HTTPS/TLS enabled for production
- [ ] Security lists restrict unnecessary access
- [ ] Database backups automated
- [ ] Secrets stored in OCI Vault (not in code)
- [ ] Monitoring and logging enabled
- [ ] Regular security updates applied

## Support

For issues or questions:
1. Check the troubleshooting section above
2. Review OCI documentation
3. Check application logs
4. Open an issue in the repository
