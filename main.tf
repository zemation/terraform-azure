provider "azurerm" {
  features {}
  # Auth via Azure CLI: run `az login` before terraform commands
  # ARM_SUBSCRIPTION_ID env var or set subscription_id here
}

# ─── Resource Group ────────────────────────────────────────────────────────────
# Everything in Azure lives inside a resource group — no AWS equivalent.
resource "azurerm_resource_group" "main" {
  name     = "rg-${var.project_name}"
  location = var.location

  tags = {
    project     = var.project_name
    managed_by  = "terraform"
  }
}

# ─── Virtual Network ───────────────────────────────────────────────────────────
resource "azurerm_virtual_network" "main" {
  name                = "${var.project_name}-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  tags = {
    project    = var.project_name
    managed_by = "terraform"
  }
}

# ─── Public Subnet ─────────────────────────────────────────────────────────────
resource "azurerm_subnet" "public" {
  name                 = "${var.project_name}-subnet-public"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = ["10.0.1.0/24"]
}

# ─── Route Table ───────────────────────────────────────────────────────────────
# Azure subnets have a default system route for internet access via public IPs.
# This explicit route table mirrors the AWS IGW + route table pattern.
resource "azurerm_route_table" "public" {
  name                = "${var.project_name}-rt-public"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  route {
    name           = "internet"
    address_prefix = "0.0.0.0/0"
    next_hop_type  = "Internet"
  }

  tags = {
    project    = var.project_name
    managed_by = "terraform"
  }
}

resource "azurerm_subnet_route_table_association" "public" {
  subnet_id      = azurerm_subnet.public.id
  route_table_id = azurerm_route_table.public.id
}
