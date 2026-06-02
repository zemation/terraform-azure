# ─── Public IP ─────────────────────────────────────────────────────────────────
# Azure requires an explicit Public IP resource — unlike AWS where EC2 handles it.
# Basic SKU is free; Standard SKU costs money. We use Basic here.
resource "azurerm_public_ip" "main" {
  name                = "${var.project_name}-pip"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = {
    project    = var.project_name
    managed_by = "terraform"
  }
}

# ─── Network Interface Card ────────────────────────────────────────────────────
# Unlike AWS (EC2 handles NIC implicitly), Azure requires an explicit NIC resource
# that wires together the subnet, public IP, and NSG.
resource "azurerm_network_interface" "main" {
  name                = "${var.project_name}-nic"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.public.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.main.id
  }

  tags = {
    project    = var.project_name
    managed_by = "terraform"
  }
}

# Associate NSG with NIC
resource "azurerm_network_interface_security_group_association" "main" {
  network_interface_id      = azurerm_network_interface.main.id
  network_security_group_id = azurerm_network_security_group.main.id
}

# ─── Linux Virtual Machine ─────────────────────────────────────────────────────
# Free tier: B1s (1 vCPU, 1 GiB RAM) — 750 hrs/month free for 12 months.
# OS disk: Standard_LRS, 30 GB — within the free 64 GB managed disk allowance.
# No AMI data source needed — Azure uses inline image reference blocks.
resource "azurerm_linux_virtual_machine" "main" {
  name                = "${var.project_name}-vm"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  size                = var.vm_size # default: Standard_B1s (free tier)
  admin_username      = var.admin_username

  network_interface_ids = [azurerm_network_interface.main.id]

  # SSH key auth — no passwords (mirrors AWS key_name pattern)
  admin_ssh_key {
    username   = var.admin_username
    public_key = file(var.ssh_public_key_path)
  }

  # Ubuntu 24.04 LTS — Azure Marketplace equivalent of the AWS AMI data source
  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  # OS disk — Standard_LRS keeps it free (Premium_LRS costs money)
  os_disk {
    name                 = "${var.project_name}-osdisk"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS" # free-tier compatible
    disk_size_gb         = 30             # within free 64 GB allowance
  }

  # Managed Identity — equivalent of AWS Instance Profile
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.main.id]
  }

  # cloud-init — identical pattern to AWS; templatefile() injects variables
  custom_data = base64encode(templatefile("${path.module}/cloud-init.yaml", {
    sysinfo_version = var.sysinfo_version
  }))

  tags = {
    project    = var.project_name
    managed_by = "terraform"
  }
}
