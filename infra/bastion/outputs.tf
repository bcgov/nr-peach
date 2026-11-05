output "bastion_name" {
  description = "Bastion host name."
  value       = azurerm_bastion_host.main.name
}

output "jumpbox_vm_id" {
  description = "Jumpbox resource ID for Azure CLI Bastion SSH."
  value       = azurerm_linux_virtual_machine.jumpbox.id
}

output "resource_group_name" {
  description = "Resource group containing Bastion and the jumpbox."
  value       = azurerm_resource_group.main.name
}
