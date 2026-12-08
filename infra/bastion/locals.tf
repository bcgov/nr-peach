locals {
  name        = "${var.app_name}-${var.app_env}"
  dns_servers = data.azurerm_virtual_network.main.dns_servers
}
