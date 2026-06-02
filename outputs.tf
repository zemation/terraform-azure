output "vm_id" {
  description = "Resource ID of the virtual machine."
  value       = azurerm_linux_virtual_machine.main.id
}

output "public_ip" {
  description = "Public IP address of the VM."
  value       = azurerm_public_ip.main.ip_address
}

output "private_ip" {
  description = "Private IP address of the VM within the VNet."
  value       = azurerm_network_interface.main.private_ip_address
}

output "ssh_command" {
  description = "Ready-to-use SSH command."
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.main.ip_address}"
}

output "resource_group_name" {
  description = "Name of the resource group containing all resources."
  value       = azurerm_resource_group.main.name
}

output "vnet_id" {
  description = "Resource ID of the Virtual Network."
  value       = azurerm_virtual_network.main.id
}

output "subnet_id" {
  description = "Resource ID of the public subnet."
  value       = azurerm_subnet.public.id
}

output "identity_client_id" {
  description = "Client ID of the User Assigned Managed Identity."
  value       = azurerm_user_assigned_identity.main.client_id
}
