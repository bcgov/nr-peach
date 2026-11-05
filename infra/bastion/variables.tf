variable "app_env" {
  description = "Environment hosting the shared access stack."
  type        = string
  default     = "tools"

  validation {
    condition     = var.app_env == "tools"
    error_message = "The Bastion access stack is deployed to tools only."
  }
}

variable "app_name" {
  description = "Application name used in resource names."
  type        = string
  default     = "nr-peach"
}

variable "bastion_subnet_address_prefix" {
  description = "Unused Bastion subnet CIDR inside the existing VNet."
  type        = string

  validation {
    condition = try(
      cidrnetmask(var.bastion_subnet_address_prefix) != "" &&
      tonumber(split("/", var.bastion_subnet_address_prefix)[1]) <= 26,
      false
    )
    error_message = "Provide an IPv4 subnet with prefix length /26 or larger."
  }
}

variable "bootstrap_ssh_public_key_path" {
  description = "Local path to an existing bootstrap SSH public key."
  type        = string

  validation {
    condition     = fileexists(pathexpand(var.bootstrap_ssh_public_key_path))
    error_message = "The bootstrap SSH public key file must exist."
  }
}

variable "common_tags" {
  description = "PEACH resource tags."
  type        = map(string)
}

variable "database_private_ips" {
  description = "PostgreSQL Private Endpoint IPv4 addresses the jumpbox may reach."
  type = object({
    dev  = string
    test = string
    prod = string
  })

  validation {
    condition = alltrue([
      for ip in values(var.database_private_ips) : can(cidrnetmask("${ip}/32"))
    ])
    error_message = "Provide IPv4 addresses without a CIDR suffix."
  }
}

variable "existing_log_analytics_workspace_id" {
  description = "Full resource ID of an existing Log Analytics workspace for Bastion audit logs. Null skips audit logging."
  type        = string
  default     = null

  validation {
    condition = var.existing_log_analytics_workspace_id == null || can(regex(
      "(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.OperationalInsights/workspaces/[^/]+$",
      var.existing_log_analytics_workspace_id
    ))
    error_message = "Provide the workspace resource ID, not its name or workspace GUID."
  }
}

variable "jumpbox_subnet_address_prefix" {
  description = "Unused jumpbox subnet CIDR inside the existing VNet."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.jumpbox_subnet_address_prefix))
    error_message = "Provide a valid IPv4 subnet CIDR."
  }
}

variable "os_disk_size_gb" {
  description = "Jumpbox OS disk size."
  type        = number
  default     = 32
}

variable "os_disk_type" {
  description = "Jumpbox OS disk storage type."
  type        = string
  default     = "StandardSSD_LRS"
}

variable "resource_group_name" {
  description = "Dedicated resource group for Bastion and the jumpbox."
  type        = string
}

variable "subscription_id" {
  description = "Tools Azure subscription ID."
  type        = string
}

variable "tenant_id" {
  description = "Microsoft Entra tenant ID."
  type        = string
}

variable "vm_image_version" {
  description = "Approved Ubuntu 24.04 image version."
  type        = string

  validation {
    condition     = var.vm_image_version != "" && var.vm_image_version != "latest"
    error_message = "Select an explicit image version rather than latest."
  }
}

variable "vm_login_principal_ids" {
  description = "Approved Entra user/group object IDs granted VM User Login."
  type        = set(string)

  validation {
    condition = length(var.vm_login_principal_ids) > 0 && alltrue([
      for id in var.vm_login_principal_ids :
      can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", id))
    ])
    error_message = "Provide at least one valid Entra object ID."
  }
}

variable "vm_size" {
  description = "Azure VM size for the jumpbox."
  type        = string
  default     = "Standard_D2als_v7"
}

variable "vnet_name" {
  description = "Existing VNet name."
  type        = string
}

variable "vnet_resource_group_name" {
  description = "Resource group containing the existing VNet."
  type        = string
}
