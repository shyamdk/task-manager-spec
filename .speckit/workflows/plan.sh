#!/bin/bash
# SpecKit Workflow: Plan
# Analyzes specifications and creates implementation plan

set -e

echo "🔍 Analyzing Task Manager SDD specifications..."
echo ""

# Validate directory structure
echo "✓ Checking specification files..."
find spec -name "*.md" -type f | while read file; do
    echo "  - $file"
done

echo ""
echo "✓ Checking contracts..."
find contracts -name "*.json" -type f | while read file; do
    echo "  - $file"
done

echo ""
echo "✓ Checking infrastructure definitions..."
if [ -d "infrastructure/terraform" ]; then
    find infrastructure/terraform -name "*.tf" -type f | while read file; do
        echo "  - $file"
    done
fi

echo ""
echo "📋 Implementation Plan:"
echo ""
echo "1. Backend (FastAPI + SQLite)"
echo "   - Generate models from domain spec"
echo "   - Generate API routes from OpenAPI spec"
echo "   - Implement OCI IAM auth middleware"
echo "   - Setup SQLite with Alembic migrations"
echo ""
echo "2. Frontend (Streamlit)"
echo "   - Generate API client library"
echo "   - Create Streamlit components"
echo "   - Implement authentication flow"
echo ""
echo "3. Infrastructure (OCI)"
echo "   - Provision via Terraform modules"
echo "   - Configure IAM policies"
echo "   - Setup networking and security"
echo ""
echo "4. Deployment"
echo "   - Local: Docker Compose with mock auth"
echo "   - OCI VM: Systemd service"
echo "   - OCI OKE: Kubernetes manifests"
echo ""
echo "✅ Planning complete. Run './speckit/workflows/generate.sh' to generate code."
