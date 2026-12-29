subscription_id = "44d80e79-9051-4a78-b819-ed7e1db15997"

resource_group_name = "RG-Birlasoft08"

location = "centralindia"

vnet_name = "FoundDesk-vnet"

vnet_address_space = ["10.10.0.0/16"]

subnet_name = "FoundDesk-subnet"

subnet_address_prefixes = ["10.10.1.0/24"]

nsg_name = "FoundDesk-nsg"

vm_name = "FoundDesk-vm-Neha"

vm_size = "Standard_B2ls_v2"

admin_username = "azureuser"

admin_ip_cidr = "103.178.166.154/32"

artifacts_storage_account_name = "founddeskblob08"

ssh_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCvk0STd/9jhh80XSMgwjX/KEl9W3nZqGVjgd2rZSNghsKrPgkwshlrhC1xjoItYv6Nk7By7w7QVuHHEh3T0S7DpyO1bUwI8VxPel1wdr9ZUrIAlYIY/XQhI7cXfEFrZWdO8oQtLQxrsIZwe3RSZIvkTvWtXu2ZrD0CODFpXM4iWVNN6BaefHFznMcEenBaTB5VJp6bB6hccgRg2XnX6JccUHQVHeCL4WBzeYtcAKNk+rXAuHaedD0aS7Pz7WfzB2mFd8b9dUoG4+yOx7TZqHQW/gO9eA8nzAc4ZWXYdWHK2ExrPMmJzlEOrC4H1roY3UpFWnVUrVHxw//C7GirZ0EOwl2uM295Qx63cqsx1qSs9GLlvfryH5SEroiNzSU7TH6Vbg2EhnEeNuN9u68axba/CR7JUI/JMmd2r1ie+10+YF5NxnptGQNUAE+RgcHzFm1teWGVlkbzOvhpdfC044tIEY2GwfygfdvR5/RY3yFUY7cwKYYkDBSJYSLLOlDWej3LST7Qo6iPIoHjAtXI6dvdlpj2t639WBzNximma/Ypp92vb97pGLcfT8es4UA3pE5VPeZx4WYnOz0dDSlIPKXQWASNSoxebaFajc+1xF9CL/0hhrtMSuku3F2QJFrqSHQezlzCR7crA+YHySquw51HrHwvDTFQ4u4okYlLwg3q7w== founddesk08"

runtime_identity_id = "/subscriptions/44d80e79-9051-4a78-b819-ed7e1db15997/resourceGroups/RG-Birlasoft08/providers/Microsoft.ManagedIdentity/userAssignedIdentities/FoundDesk"

tags = {

  Environment = "Development"

  Project = "FoundDesk"

  ManagedBy = "Terraform"

  Team = "Birlasoft08"

}
