# Task Manager – Specification-Driven Development (SDD)

A comprehensive System Design Document (SDD) for a task management application with deployment flexibility across local, OCI VM, and OCI OKE environments.

## 🎯 Overview

This repository defines a **specification-first** approach to building a task management system using:
- **Backend**: FastAPI + SQLite
- **Frontend**: Streamlit (with support for alternative frameworks)
- **Authentication**: OCI IAM (production) / Mock auth (local)
- **Deployment**: Local Docker, OCI Compute VM, OCI Kubernetes Engine (OKE)
- **Infrastructure**: Terraform modules for OCI resources

## 📋 Features

- ✅ RESTful API with OpenAPI 3.0 specification
- ✅ Dual authentication (OCI IAM + Mock for local dev)
- ✅ SQLite database with migrations
- ✅ Streamlit web UI (extensible to other frameworks)
- ✅ Complete Terraform modules for OCI infrastructure
- ✅ Docker and Kubernetes deployment configurations
- ✅ Comprehensive specifications and contracts
- ✅ Export/share mechanism for distributing the SDD

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    Frontend Layer                        │
│  ┌────────────┐  ┌────────────┐  ┌────────────┐       │
│  │ Streamlit  │  │   React    │  │    Vue     │       │
│  │   (default)│  │ (optional) │  │ (optional) │       │
│  └──────┬─────┘  └──────┬─────┘  └──────┬─────┘       │
└─────────┼────────────────┼────────────────┼─────────────┘
          │                │                │
          └────────────────┼────────────────┘
                           │ REST API
┌──────────────────────────┼─────────────────────────────┐
│                  Backend Layer (FastAPI)                │
│  ┌────────────┐  ┌────────────┐  ┌────────────┐       │
│  │    Auth    │  │    API     │  │  Business  │       │
│  │ Middleware │→ │  Handlers  │→ │   Logic    │       │
│  └────────────┘  └────────────┘  └──────┬─────┘       │
└─────────────────────────────────────────┼─────────────┘
                                           │
┌──────────────────────────────────────────┼─────────────┐
│                    Data Layer                            │
│  ┌────────────────────────────────────────┐             │
│  │         SQLite Database                │             │
│  │  ┌──────────┐  ┌────────────────────┐ │             │
│  │  │  Tasks   │  │ Schema Migrations  │ │             │
│  │  └──────────┘  └────────────────────┘ │             │
│  └────────────────────────────────────────┘             │
└─────────────────────────────────────────────────────────┘
```

## 📁 Repository Structure

```
task-manager-spec/
├── .speckit/                    # SpecKit automation
│   ├── config.yaml             # SpecKit configuration
│   └── workflows/              # Automation scripts
│       ├── plan.sh             # Generate implementation plan
│       ├── validate.sh         # Validate specifications
│       └── export.sh           # Export SDD bundle
│
├── spec/                       # Specifications
│   ├── system.md               # System overview
│   ├── domain.md               # Domain model and business rules
│   ├── frontend.md             # Frontend specifications
│   ├── security.md             # Security & authentication
│   └── database/
│       └── schema.md           # Database schema and migrations
│
├── contracts/                  # API contracts
│   ├── openapi.yaml            # Complete OpenAPI 3.0 specification
│   ├── task.schema.json        # Task entity schema
│   ├── task-create.schema.json # Task creation schema
│   └── task-update.schema.json # Task update schema
│
├── infrastructure/             # Infrastructure as Code
│   ├── terraform/              # Terraform modules
│   │   ├── README.md           # Terraform documentation
│   │   ├── common/             # VCN, networking, security
│   │   └── vm/                 # OCI Compute deployment
│   └── migrations/             # Database migrations
│       └── versions/
│           └── 001_initial_schema.sql
│
├── README.md                   # This file
└── DEPLOYMENT_GUIDE.md         # Detailed deployment guide
```

## 🚀 Quick Start

### 1. Explore the Specifications

```bash
# If you received this as a bundle, extract it:
# tar -xzf task-manager-sdd-bundle_*.tar.gz
# cd task-manager-sdd-bundle_*

# If cloning from a Git repository (once published):
# git clone https://github.com/your-org/task-manager-spec.git
# cd task-manager-spec

# Review specifications
ls spec/

# Validate specifications
./.speckit/workflows/validate.sh

# Generate implementation plan
./.speckit/workflows/plan.sh
```

### 2. Local Deployment (Docker)

See [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md#local-deployment) for complete instructions.

**Quick start:**
- Backend: Implement FastAPI following [contracts/openapi.yaml](contracts/openapi.yaml)
- Frontend: Implement Streamlit following [spec/frontend.md](spec/frontend.md)
- Database: Use schema from [spec/database/schema.md](spec/database/schema.md)

**Login**: Use mock usernames like `john`, `jane`, or `admin` (no password required)

### 3. OCI Deployment

**Prerequisites:**
- OCI account with appropriate permissions
- OCI CLI configured
- Terraform 1.5+ installed

**Configure OCI parameters:**

```bash
# Copy and edit the OCI parameters file
cp oci-parameters.yaml.template oci-parameters.yaml
vim oci-parameters.yaml
```

**Deploy infrastructure:**

```bash
# Deploy networking (VCN, subnets, security)
cd infrastructure/terraform/common
terraform init && terraform apply

# Deploy to OCI VM
cd ../vm
terraform init && terraform apply -var-file=../../oci-parameters.yaml
```

See [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) for detailed instructions.

## 📦 Export and Share

This SDD can be exported as a distributable bundle for sharing with team members:

```bash
# Create distributable bundle
./.speckit/workflows/export.sh

# This creates:
# export/task-manager-sdd-bundle_YYYYMMDD_HHMMSS.tar.gz
```

**Recipients can:**
1. Extract the bundle
2. Edit `oci-parameters.yaml` with their OCI details
3. Run validation: `.speckit/workflows/validate.sh`
4. Deploy to their environment

## 🔧 Customization

### Change Frontend Framework

The system is designed to support any frontend framework:

1. Review the API contract: [contracts/openapi.yaml](contracts/openapi.yaml)
2. Generate client library:
   ```bash
   openapi-generator-cli generate \
     -i contracts/openapi.yaml \
     -g typescript-fetch \
     -o generated/clients/typescript
   ```
3. Build your frontend using the generated client

### Modify OCI Infrastructure

Edit Terraform variables in `infrastructure/terraform/*/variables.tf`:

```hcl
# Change instance shape
instance_shape = "VM.Standard.E4.Flex"
instance_ocpus = 2
instance_memory_gb = 16

# Change OKE node count
node_pool_size = 3
```

### Extend Domain Model

1. Update [spec/domain.md](spec/domain.md)
2. Update [contracts/task.schema.json](contracts/task.schema.json)
3. Update [contracts/openapi.yaml](contracts/openapi.yaml)
4. Create new database migration in [infrastructure/migrations/](infrastructure/migrations/)

## 🔐 Security

- **OCI IAM Integration**: Production deployments use OCI's native identity and access management
- **Mock Authentication**: Local development simulates users without OCI credentials
- **Role-Based Access Control (RBAC)**: Users and Administrators roles
- **HTTPS/TLS**: Supported via OCI Load Balancer or cert-manager (OKE)
- **Security Best Practices**: See [spec/security.md](spec/security.md)

## 📚 Documentation

| Document | Description |
|----------|-------------|
| [spec/system.md](spec/system.md) | System overview and architecture |
| [spec/domain.md](spec/domain.md) | Domain model and business rules |
| [spec/frontend.md](spec/frontend.md) | Frontend architecture and UI design |
| [spec/security.md](spec/security.md) | Authentication and authorization |
| [spec/database/schema.md](spec/database/schema.md) | Database schema and queries |
| [contracts/openapi.yaml](contracts/openapi.yaml) | Complete OpenAPI 3.0 specification |
| [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) | Step-by-step deployment instructions |
| [infrastructure/terraform/README.md](infrastructure/terraform/README.md) | Terraform modules documentation |

## 🧪 Development Workflow

1. **Plan**: Review specifications and create implementation plan
   ```bash
   ./.speckit/workflows/plan.sh
   ```

2. **Validate**: Ensure all specifications are valid
   ```bash
   ./.speckit/workflows/validate.sh
   ```

3. **Develop**: Implement according to specifications
   - Backend follows [contracts/openapi.yaml](contracts/openapi.yaml)
   - Frontend follows [spec/frontend.md](spec/frontend.md)
   - Database follows [spec/database/schema.md](spec/database/schema.md)

4. **Test**:
   - Unit tests for business logic
   - Integration tests for API endpoints
   - E2E tests for user workflows

5. **Deploy**: Use Terraform modules for infrastructure
   ```bash
   cd infrastructure/terraform/vm  # or oke
   terraform apply
   ```

## 🎛️ Configuration

### Environment Variables

**Backend:**
```bash
AUTH_MODE=local              # "local" or "oci"
DATABASE_URL=sqlite:///./data/tasks.db
ALLOWED_ORIGINS=http://localhost:8501
OCI_CONFIG_FILE=~/.oci/config
OCI_TENANCY_OCID=ocid1.tenancy...
```

**Frontend:**
```bash
API_BASE_URL=http://localhost:8000/api/v1
AUTH_MODE=local
PAGE_TITLE=Task Manager
```

### OCI Parameters

Edit `oci-parameters.yaml`:
```yaml
oci:
  tenancy_ocid: "ocid1.tenancy.oc1..<your-tenancy>"
  user_ocid: "ocid1.user.oc1..<your-user>"
  compartment_ocid: "ocid1.compartment.oc1..<your-compartment>"
  region: "us-ashburn-1"
  api_fingerprint: "<your-fingerprint>"
  private_key_path: "~/.oci/oci_api_key.pem"

application:
  app_name: "task-manager"
  environment: "prod"

compute:
  instance_shape: "VM.Standard.E4.Flex"
  instance_ocpus: 1
  instance_memory_gb: 8
```

## 💰 Cost Estimation

### Local Deployment
- **Cost**: $0 (runs on your machine)

### OCI VM Deployment
- Compute (1 OCPU, 8GB): ~$30/month
- Block Volume (50GB): ~$2.50/month
- Network: ~$5/month
- **Total**: ~$37.50/month

### OCI OKE Deployment
- OKE Cluster: $0 (control plane is free)
- Compute Nodes (2x 1 OCPU, 8GB): ~$60/month
- Load Balancer: ~$20/month
- Block Volumes: ~$5/month
- **Total**: ~$85/month

*Prices are estimates and may vary by region and usage*

## 🔄 Version Control

To track changes and collaborate, initialize a Git repository:

```bash
# Initialize Git repository (if not already done)
cd /path/to/task-manager-spec
git init

# Add all files
git add .

# Create initial commit
git commit -m "Initial commit: Task Manager SDD"

# Optional: Push to remote repository
# git remote add origin https://github.com/your-org/task-manager-spec.git
# git branch -M main
# git push -u origin main
```

## 🤝 Contributing

This is a specification-driven project. To contribute:

1. **Propose changes to specifications first** (in `spec/` directory)
2. **Update contracts** if API changes (in `contracts/` directory)
3. **Validate specifications** before submitting
   ```bash
   ./.speckit/workflows/validate.sh
   ```

## 📄 License

MIT License - See LICENSE file for details

## 🆘 Support

- **Deployment Issues**: See [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md#troubleshooting)
- **OCI Documentation**: https://docs.oracle.com/en-us/iaas/
- **Terraform Provider**: https://registry.terraform.io/providers/oracle/oci/latest/docs
- **FastAPI**: https://fastapi.tiangolo.com/
- **Streamlit**: https://docs.streamlit.io/

## 🗺️ Roadmap

- [x] Core specifications
- [x] API contracts (OpenAPI)
- [x] Database schema
- [x] Terraform modules for OCI
- [x] Authentication (OCI IAM + Mock)
- [x] Deployment configurations
- [ ] Backend implementation (FastAPI)
- [ ] Frontend implementation (Streamlit)
- [ ] Alternative frontend (React)
- [ ] CI/CD pipelines
- [ ] Monitoring and alerting
- [ ] Advanced features (comments, attachments, etc.)

## 📞 Contact

For questions or issues, please open an issue in this repository.

---

**Built with ❤️ using Specification-Driven Development and GitHub SpecKit**
