variable "subscription_id" {
  description = "Azure subscription ID for the FoundDesk deployment."
  type        = string
  default     = "44d80e79-9051-4a78-b819-ed7e1db15997"
}

variable "resource_group_name" {
  description = "Existing resource group for the state storage account."
  type        = string
  default     = "RG-Birlasoft08"
}

variable "storage_account_name" {
  description = "Globally unique Storage Account name for Terraform state."
  type        = string
  default     = "founddeskblob08"
}

variable "container_name" {
  description = "Private Blob container used for Terraform state."
  type        = string
  default     = "tfstate"
}

variable "tags" {
  description = "Tags applied to the Terraform state Storage Account."
  type        = map(string)
  default = {
    project     = "founddesk"
    team        = "t08"
    environment = "lab"
    managed_by  = "terraform"
  }
}
