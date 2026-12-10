data "azurerm_virtual_network" "main" {
  name                = var.vnet_name
  resource_group_name = var.vnet_resource_group_name
}

resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = data.azurerm_virtual_network.main.location
  tags     = var.common_tags

  lifecycle {
    ignore_changes = [tags]
  }
}

# -----------------------------------------
# Bastion subnet NSG
# Rules required by Azure Bastion: https://learn.microsoft.com/azure/bastion/bastion-nsg
# -----------------------------------------
resource "azurerm_network_security_group" "bastion" {
  name                = "${local.name}-bastion-nsg"
  location            = data.azurerm_virtual_network.main.location
  resource_group_name = var.vnet_resource_group_name
  tags                = var.common_tags

  # --- InBound Rules ---
  security_rule {
    name                       = "AllowHttpsInBound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "Internet"
    source_port_range          = "*"
    destination_address_prefix = "*"
    destination_port_range     = "443"
  }
  security_rule {
    name                       = "AllowGatewayManagerInBound"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "GatewayManager"
    source_port_range          = "*"
    destination_address_prefix = "*"
    destination_port_range     = "443"
  }
  security_rule {
    name                       = "AllowAzureLoadBalancerInBound"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "AzureLoadBalancer"
    source_port_range          = "*"
    destination_address_prefix = "*"
    destination_port_range     = "443"
  }
  security_rule {
    name                       = "AllowBastionHostCommunicationInBound"
    priority                   = 130
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_address_prefix      = "VirtualNetwork"
    source_port_range          = "*"
    destination_address_prefix = "VirtualNetwork"
    destination_port_ranges    = ["8080", "5701"]
  }
  security_rule {
    name                       = "DenyAllInBound"
    priority                   = 900
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "*"
    destination_port_range     = "*"
  }

  # --- OutBound Rules ---
  security_rule {
    name                       = "AllowAzureCloudOutBound"
    priority                   = 100
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "AzureCloud"
    destination_port_range     = "443"
  }
  security_rule {
    name                       = "AllowBastionHostCommunicationOutBound"
    priority                   = 110
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_address_prefix      = "VirtualNetwork"
    source_port_range          = "*"
    destination_address_prefix = "VirtualNetwork"
    destination_port_ranges    = ["8080", "5701"]
  }
  security_rule {
    name                       = "AllowSessionValidationOutBound"
    priority                   = 120
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "Internet"
    destination_port_range     = "80"
  }
  security_rule {
    name                       = "AllowSshRdpOutBound"
    priority                   = 200
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "VirtualNetwork"
    destination_port_ranges    = ["22", "3389"]
  }
  security_rule {
    name                       = "DenyAllOutBound"
    priority                   = 900
    direction                  = "Outbound"
    access                     = "Deny"
    protocol                   = "*"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "*"
    destination_port_range     = "*"
  }

  lifecycle {
    ignore_changes = [tags]
  }
}

# -----------------------------------------
# Jumpbox subnet NSG
# -----------------------------------------
resource "azurerm_network_security_group" "jumpbox" {
  name                = "${local.name}-jumpbox-nsg"
  location            = data.azurerm_virtual_network.main.location
  resource_group_name = var.vnet_resource_group_name
  tags                = var.common_tags

  # --- InBound Rules ---
  security_rule {
    name                       = "AllowBastionSshInBound"
    priority                   = 200
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = var.bastion_subnet_address_prefix
    source_port_range          = "*"
    destination_address_prefix = var.jumpbox_subnet_address_prefix
    destination_port_range     = "22"
  }
  security_rule {
    name                       = "DenyAllInBound"
    priority                   = 900
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "*"
    destination_port_range     = "*"
  }

  # --- OutBound Rules ---
  # HTTP(S) egress allows any Internet destination for OS updates and Entra login; narrow to approved firewall destinations if Public Cloud publishes them.
  security_rule {
    name                       = "AllowInternetOutBound"
    priority                   = 100
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "Internet"
    destination_port_ranges    = ["80", "443"]
  }
  security_rule {
    name                       = "AllowDevDatabaseOutBound"
    priority                   = 200
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "${var.database_private_ips.dev}/32"
    destination_port_range     = "5432"
  }
  security_rule {
    name                       = "AllowTestDatabaseOutBound"
    priority                   = 210
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "${var.database_private_ips.test}/32"
    destination_port_range     = "5432"
  }
  security_rule {
    name                       = "AllowProdDatabaseOutBound"
    priority                   = 220
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "${var.database_private_ips.prod}/32"
    destination_port_range     = "5432"
  }
  # Uses the VNet custom DNS servers, falling back to Azure DNS when none are set.
  security_rule {
    name                         = "AllowDnsOutBound"
    priority                     = 300
    direction                    = "Outbound"
    access                       = "Allow"
    protocol                     = "*"
    source_address_prefix        = "*"
    source_port_range            = "*"
    destination_address_prefix   = length(local.dns_servers) == 0 ? "AzurePlatformDNS" : null
    destination_address_prefixes = length(local.dns_servers) > 0 ? local.dns_servers : null
    destination_port_range       = "53"
  }
  security_rule {
    name                       = "DenyAllOutBound"
    priority                   = 900
    direction                  = "Outbound"
    access                     = "Deny"
    protocol                   = "*"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "*"
    destination_port_range     = "*"
  }

  lifecycle {
    ignore_changes = [tags]
  }
}

# -----------------------------------------
# Subnets in the existing spoke VNet
# -----------------------------------------
resource "azapi_resource" "bastion_subnet" {
  type      = "Microsoft.Network/virtualNetworks/subnets@2024-05-01"
  name      = "AzureBastionSubnet"
  parent_id = data.azurerm_virtual_network.main.id
  locks     = [data.azurerm_virtual_network.main.id]

  body = {
    properties = {
      addressPrefix         = var.bastion_subnet_address_prefix
      defaultOutboundAccess = false
      networkSecurityGroup = {
        id = azurerm_network_security_group.bastion.id
      }
    }
  }
}

resource "azapi_resource" "jumpbox_subnet" {
  type      = "Microsoft.Network/virtualNetworks/subnets@2024-05-01"
  name      = "${local.name}-jumpbox-subnet"
  parent_id = data.azurerm_virtual_network.main.id
  locks     = [data.azurerm_virtual_network.main.id]

  body = {
    properties = {
      addressPrefix         = var.jumpbox_subnet_address_prefix
      defaultOutboundAccess = false
      networkSecurityGroup = {
        id = azurerm_network_security_group.jumpbox.id
      }
    }
  }
}

# -----------------------------------------
# Bastion and jumpbox
# -----------------------------------------
resource "azurerm_public_ip" "bastion" {
  name                = "${local.name}-bastion-pip"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.common_tags

  lifecycle {
    ignore_changes = [tags]
  }
}

resource "azurerm_bastion_host" "main" {
  name                   = "${local.name}-bastion"
  resource_group_name    = azurerm_resource_group.main.name
  location               = azurerm_resource_group.main.location
  sku                    = "Standard"
  scale_units            = 2
  tunneling_enabled      = true
  file_copy_enabled      = false
  ip_connect_enabled     = false
  shareable_link_enabled = false
  tags                   = var.common_tags

  ip_configuration {
    name                 = "configuration"
    subnet_id            = azapi_resource.bastion_subnet.id
    public_ip_address_id = azurerm_public_ip.bastion.id
  }

  lifecycle {
    ignore_changes = [tags]
  }
}

resource "azurerm_monitor_action_group" "action_group" {
  name                = "${local.name}-bastion-alert-ag"
  resource_group_name = azurerm_resource_group.main.name
  short_name          = "bastionalert"

  arm_role_receiver {
    name                    = "alertowners"
    role_id                 = local.role_id
    use_common_alert_schema = local.default_common_alert_schema
  }

  tags = var.common_tags

  lifecycle {
    ignore_changes = [tags]
  }
}

resource "azurerm_monitor_metric_alert" "bastion_deployed" {
  name                = "${local.name}-bastion-deployed"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_bastion_host.main.id]
  description         = "Bastion is deployed and incurring costs. Destroy the stack when it is no longer needed."
  auto_mitigate       = local.default_auto_mitigate
  frequency           = local.default_frequency
  severity            = 3
  window_size         = local.default_window_size

  criteria {
    metric_namespace = "Microsoft.Network/bastionHosts"
    metric_name      = "pingmesh"
    aggregation      = "Average"
    operator         = "GreaterThanOrEqual"
    threshold        = 0
  }

  action {
    action_group_id = azurerm_monitor_action_group.action_group.id
  }

  tags = var.common_tags

  lifecycle {
    ignore_changes = [tags]
  }

  depends_on = [azurerm_monitor_action_group.action_group]
}

resource "azurerm_network_interface" "jumpbox" {
  name                = "${local.name}-jumpbox-nic"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  tags                = var.common_tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azapi_resource.jumpbox_subnet.id
    private_ip_address_allocation = "Dynamic"
  }

  lifecycle {
    ignore_changes = [tags]
  }
}

resource "tls_private_key" "jumpbox_ephemeral" {
  algorithm = "ED25519"
}

resource "azurerm_linux_virtual_machine" "jumpbox" {
  name                            = "${local.name}-jumpbox"
  resource_group_name             = azurerm_resource_group.main.name
  location                        = azurerm_resource_group.main.location
  size                            = var.vm_size
  admin_username                  = "peachadmin"
  disable_password_authentication = true
  encryption_at_host_enabled      = false
  provision_vm_agent              = true
  patch_mode                      = "AutomaticByPlatform"
  patch_assessment_mode           = "AutomaticByPlatform"
  network_interface_ids           = [azurerm_network_interface.jumpbox.id]
  tags                            = var.common_tags

  admin_ssh_key {
    username   = "peachadmin"
    public_key = tls_private_key.jumpbox_ephemeral.public_key_openssh
  }

  identity {
    type = "SystemAssigned"
  }

  os_disk {
    name                 = "${local.name}-jumpbox-os"
    caching              = "ReadWrite"
    storage_account_type = var.os_disk_type
    disk_size_gb         = var.os_disk_size_gb
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "24.04.202610210"
  }

  lifecycle {
    ignore_changes = [tags]
  }
}

resource "azurerm_virtual_machine_extension" "entra" {
  name                       = "AADSSHLoginForLinux"
  virtual_machine_id         = azurerm_linux_virtual_machine.jumpbox.id
  publisher                  = "Microsoft.Azure.ActiveDirectory"
  type                       = "AADSSHLoginForLinux"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
  tags                       = var.common_tags

  lifecycle {
    ignore_changes = [tags]
  }
}

resource "azurerm_role_assignment" "vm_login" {
  for_each = var.vm_login_principal_ids

  scope                = azurerm_linux_virtual_machine.jumpbox.id
  role_definition_name = "Virtual Machine User Login"
  principal_id         = each.value
}

resource "azurerm_monitor_diagnostic_setting" "bastion" {
  count = var.existing_log_analytics_workspace_id != null ? 1 : 0

  name                       = "${local.name}-bastion-audit"
  target_resource_id         = azurerm_bastion_host.main.id
  log_analytics_workspace_id = var.existing_log_analytics_workspace_id

  enabled_log {
    category = "BastionAuditLogs"
  }
}
