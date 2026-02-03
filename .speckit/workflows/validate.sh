#!/bin/bash
# SpecKit Workflow: Validate
# Validates all specifications and contracts

set -e

echo "🔎 Validating Task Manager SDD..."
echo ""

ERRORS=0

# Validate JSON schemas
echo "Validating JSON contracts..."
for file in contracts/*.json; do
    if [ -f "$file" ]; then
        if python3 -m json.tool "$file" > /dev/null 2>&1; then
            echo "  ✓ $file"
        else
            echo "  ✗ $file - Invalid JSON"
            ERRORS=$((ERRORS + 1))
        fi
    fi
done

# Validate Terraform if present
if [ -d "infrastructure/terraform" ]; then
    echo ""
    echo "Validating Terraform configurations..."
    for dir in infrastructure/terraform/*/; do
        if [ -d "$dir" ]; then
            echo "  Checking $dir..."
            cd "$dir"
            if command -v terraform &> /dev/null; then
                terraform fmt -check -recursive . || ERRORS=$((ERRORS + 1))
                terraform validate || ERRORS=$((ERRORS + 1))
            else
                echo "  ⚠ Terraform not installed, skipping validation"
            fi
            cd - > /dev/null
        fi
    done
fi

# Check required files
echo ""
echo "Checking required specification files..."
REQUIRED_FILES=(
    "spec/system.md"
    "spec/domain.md"
    "spec/api.md"
    "spec/security.md"
    "spec/deployment.md"
)

for file in "${REQUIRED_FILES[@]}"; do
    if [ -f "$file" ]; then
        echo "  ✓ $file"
    else
        echo "  ✗ $file - Missing"
        ERRORS=$((ERRORS + 1))
    fi
done

echo ""
if [ $ERRORS -eq 0 ]; then
    echo "✅ All validations passed!"
    exit 0
else
    echo "❌ Validation failed with $ERRORS error(s)"
    exit 1
fi
