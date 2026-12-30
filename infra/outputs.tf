output "resource_group_name" {
  description = "Existing Azure Resource Group hosting FoundDesk."
  value       = data.azurerm_resource_group.rg.name
}

output "vm_name" {
  description = "Name of the FoundDesk Ubuntu VM."
  value       = azurerm_linux_virtual_machine.webvm.name
}

output "vm_id" {
  description = "Azure resource ID of the FoundDesk VM."
  value       = azurerm_linux_virtual_machine.webvm.id
}

output "public_ip" {
  description = "Public IP address of the FoundDesk VM."
  value       = azurerm_public_ip.pip.ip_address
}

output "private_ip" {
  description = "Private IP address of the FoundDesk VM."
  value       = azurerm_network_interface.nic.private_ip_address
}

output "vnet_name" {
  description = "Virtual Network name."
  value       = azurerm_virtual_network.vnet.name
}

output "subnet_name" {
  description = "Subnet name."
  value       = azurerm_subnet.subnet.name
}

output "nsg_name" {
  description = "Network Security Group name."
  value       = azurerm_network_security_group.nsg.name
}

output "artifacts_storage_account_name" {
  description = "Storage Account used for FoundDesk artifacts and Terraform state."
  value       = data.azurerm_storage_account.artifacts.name
}

output "releases_container_name" {
  description = "Private Blob container for FoundDesk releases."
  value       = azurerm_storage_container.releases.name
}

output "runtime_identity_id" {
  description = "Resource ID of the user-assigned identity attached to the FoundDesk VM."
  value       = var.runtime_identity_id
}

output "ssh_command" {
  description = "SSH command using your local private key."
  value       = "ssh -i ~/.ssh/founddesk-key ${var.admin_username}@${azurerm_public_ip.pip.ip_address}"
}

output "ssh_tunnel_command" {
  description = "Local SSH port-forwarding command for FoundDesk (8080), Grafana (3000), and Prometheus (9090)."
  value       = "ssh -i ~/.ssh/founddesk-key -N -L 8080:127.0.0.1:80 -L 3000:127.0.0.1:3000 -L 9090:127.0.0.1:9090 ${var.admin_username}@${azurerm_public_ip.pip.ip_address}"
}

