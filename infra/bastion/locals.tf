locals {
  default_auto_mitigate       = false  # Alert needs to be stateless for continuous evaluation and firing
  default_common_alert_schema = true   # Use Azure Monitor's standard notification format.
  default_frequency           = "PT1H" # 1 hour
  default_window_size         = "PT6H" # 6 hours
  dns_servers                 = data.azurerm_virtual_network.main.dns_servers
  name                        = "${var.app_name}-${var.app_env}"
  role_id                     = "8e3af657-a8ff-443c-a75c-2fe8c4bcb635" # "Owner" Entra role for ARM role-based alerting
}
