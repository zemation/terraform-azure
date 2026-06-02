# ─── Remote State Backend ──────────────────────────────────────────────────────
# Azure Blob Storage replaces AWS S3 for state storage.
# State locking is NATIVE via blob leases — no DynamoDB equivalent needed.
# The storage account must be created BEFORE running `terraform init`.
# Run bootstrap.sh first to create the prerequisite resources.
#
# Auth: uses your active `az login` session (use_azuread_auth = true).
# Never hardcode access keys here — use environment variables instead:
#   export ARM_SUBSCRIPTION_ID="..."
#   export ARM_TENANT_ID="..."

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "zemationtfstate"  # globally unique — update in bootstrap.sh if taken
    container_name       = "tfstate"
    key                  = "azure.terraform.tfstate"
    use_azuread_auth     = true
  }
}
