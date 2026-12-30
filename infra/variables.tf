variable "subscription_id" {
  description = "Azure subscription ID for FoundDesk deployment."
  type        = string
}

variable "resource_group_name" {
  description = "Existing Azure Resource Group name."
  type        = string
  default     = "RG-Birlasoft08"
}

variable "location" {
  description = "Azure region for FoundDesk resources."
  type        = string
  default     = "centralindia"
}

variable "name_prefix" {
  description = "Prefix for FoundDesk resource names."
  type        = string
  default     = "founddesk"
}

variable "vnet_name" {
  description = "Virtual Network name for FoundDesk."
  type        = string
  default     = "founddesk-vnet"
}

variable "vnet_address_space" {
  description = "Address space CIDR blocks for the FoundDesk VNet."
  type        = list(string)
  default     = ["10.10.0.0/16"]
}

variable "subnet_name" {
  description = "Subnet name for the FoundDesk VM."
  type        = string
  default     = "founddesk-snet"
}

variable "subnet_address_prefixes" {
  description = "Address prefixes for the FoundDesk subnet."
  type        = list(string)
  default     = ["10.10.1.0/24"]
}

variable "nsg_name" {
  description = "Network Security Group name for FoundDesk."
  type        = string
  default     = "founddesk-nsg"
}

variable "vm_name" {
  description = "Ubuntu Linux VM name for FoundDesk."
  type        = string
  default     = "founddesk-vm"
}

variable "vm_size" {
  description = "Azure VM SKU for FoundDesk."
  type        = string
  default     = "Standard_B2s"
}

variable "admin_username" {
  description = "SSH admin username for the FoundDesk VM."
  type        = string
  default     = "azureuser"
}

variable "admin_ip_cidr" {
  description = "CIDR block allowed to SSH to the VM."
  type        = string

  validation {
    condition     = can(cidrhost(var.admin_ip_cidr, 0))
    error_message = "Enter a valid IP CIDR for admin_ip_cidr."
  }
}

variable "ssh_public_key" {
  description = "SSH public key installed on the FoundDesk VM."
  type        = string
}

variable "bootstrap_script_path" {
  description = "Path to the cloud-init bootstrap script relative to infra/."
  type        = string
  default     = "../scripts/bootstrap.sh"
}

variable "artifacts_storage_account_name" {
  description = "Globally unique Storage Account used for FoundDesk artifacts and Terraform state."
  type        = string
  default     = "founddeskblob08"
}

variable "artifact_container_name" {
  description = "Private Blob container used for versioned FoundDesk release packages."
  type        = string
  default     = "founddesk-releases"
}

variable "runtime_identity_id" {
  description = "Resource ID of the User-Assigned Managed Identity attached to the VM."
  type        = string
}

variable "tags" {
  description = "Resource tags applied to FoundDesk Azure resources."
  type        = map(string)
  default = {
    project     = "founddesk"
    team        = "t08"
    environment = "lab"
    managed_by  = "terraform"
  }
}
