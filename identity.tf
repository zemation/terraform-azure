# ─── User Assigned Managed Identity ───────────────────────────────────────────
# Azure equivalent of an AWS IAM Role + Instance Profile.
# "User Assigned" means it can be reused across multiple VMs (recommended over
# System Assigned for most setups).
# No policies attached yet — ready to extend (e.g. Storage Blob Data Reader).
resource "azurerm_user_assigned_identity" "main" {
  name                = "${var.project_name}-identity"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  tags = {
    project    = var.project_name
    managed_by = "terraform"
  }
}

# ─── Role Assignment ───────────────────────────────────────────────────────────
# Equivalent of attaching an IAM policy to the role.
# Currently grants Reader on the resource group — safe, zero-cost, good baseline.
# Extend by adding more azurerm_role_assignment blocks (e.g. "Storage Blob Data Reader").
resource "azurerm_role_assignment" "reader" {
  scope                = azurerm_resource_group.main.id
  role_definition_name = "Reader"
  principal_id         = azurerm_user_assigned_identity.main.principal_id
}
