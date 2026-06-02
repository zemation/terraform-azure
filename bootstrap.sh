#!/bin/bash
# ─── bootstrap.sh ─────────────────────────────────────────────────────────────
# Creates the Azure prerequisites for Terraform remote state.
# Must be run ONCE before `terraform init`.
#
# AWS equivalent: manually creating the S3 bucket + DynamoDB table.
# Azure equivalent: creating a Storage Account + Blob Container.
# State locking is native to Azure Blob — no separate resource needed.
#
# Usage:
#   chmod +x bootstrap.sh
#   ./bootstrap.sh
#
# Prerequisites:
#   - Azure CLI installed: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli
#   - Logged in: az login
#   - Correct subscription selected: az account set --subscription "<name or id>"

set -euo pipefail

# ─── Config — update these if the storage account name is taken ───────────────
RESOURCE_GROUP="rg-terraform-state"
STORAGE_ACCOUNT="zemationtfstate"   # must be 3-24 chars, lowercase, globally unique
CONTAINER="tfstate"
LOCATION="eastus"

echo "==> Checking Azure CLI login..."
az account show --output none || { echo "ERROR: Run 'az login' first."; exit 1; }

echo "==> Active subscription:"
az account show --query "{name:name, id:id}" --output table

echo ""
read -rp "Proceed with this subscription? (y/N): " confirm
[[ "$confirm" =~ ^[Yy]$ ]] || { echo "Aborted."; exit 0; }

echo ""
echo "==> Creating resource group: $RESOURCE_GROUP in $LOCATION..."
az group create \
  --name "$RESOURCE_GROUP" \
  --location "$LOCATION" \
  --output none

echo "==> Creating storage account: $STORAGE_ACCOUNT (Standard_LRS = free tier)..."
az storage account create \
  --name "$STORAGE_ACCOUNT" \
  --resource-group "$RESOURCE_GROUP" \
  --location "$LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 \
  --access-tier Hot \
  --allow-blob-public-access false \
  --output none

echo "==> Creating blob container: $CONTAINER..."
az storage container create \
  --name "$CONTAINER" \
  --account-name "$STORAGE_ACCOUNT" \
  --auth-mode login \
  --output none

echo ""
echo "✅ Bootstrap complete!"
echo ""
echo "State backend resources:"
echo "  Resource Group : $RESOURCE_GROUP"
echo "  Storage Account: $STORAGE_ACCOUNT"
echo "  Container      : $CONTAINER"
echo ""
echo "Next steps:"
echo "  1. Update backend.tf storage_account_name if you changed STORAGE_ACCOUNT above"
echo "  2. Run: terraform init"
echo "  3. Run: cp terraform.tfvars.example terraform.tfvars && edit it"
echo "  4. Run: terraform plan"
echo "  5. Run: terraform apply"
