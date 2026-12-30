############################################
# Existing Azure Resource Group
############################################

data "azurerm_resource_group" "rg" {
  name = var.resource_group_name
}

############################################
# Artifact Storage
############################################

data "azurerm_storage_account" "artifacts" {
  name                = var.artifacts_storage_account_name
  resource_group_name = data.azurerm_resource_group.rg.name
}

resource "azurerm_storage_container" "releases" {
  name                  = var.artifact_container_name
  storage_account_id    = data.azurerm_storage_account.artifacts.id
  container_access_type = "private"
}

############################################
# Virtual Network
############################################

resource "azurerm_virtual_network" "vnet" {
  name                = var.vnet_name
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  address_space = var.vnet_address_space

  tags = var.tags
}

############################################
# Subnet
############################################

resource "azurerm_subnet" "subnet" {
  name                 = var.subnet_name
  resource_group_name  = data.azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name

  address_prefixes = var.subnet_address_prefixes
}

############################################
# Network Security Group (SSH Allowlist Only)
############################################

resource "azurerm_network_security_group" "nsg" {
  name                = var.nsg_name
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  security_rule {
    name                       = "AllowSSHFromApprovedIP"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.admin_ip_cidr
    destination_address_prefix = "*"
  }

  tags = var.tags
}

############################################
# Standard Public IP
############################################

resource "azurerm_public_ip" "pip" {
  name                = "${var.name_prefix}-public-ip"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  allocation_method = "Static"
  sku               = "Standard"

  tags = var.tags
}

############################################
# Network Interface
############################################

resource "azurerm_network_interface" "nic" {
  name                = "${var.name_prefix}-nic"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.pip.id
  }

  tags = var.tags
}

############################################
# NSG Association
############################################

resource "azurerm_network_interface_security_group_association" "association" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

############################################
# Ubuntu Linux Virtual Machine (FoundDesk)
############################################

resource "azurerm_linux_virtual_machine" "webvm" {
  name                = var.vm_name
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  size           = var.vm_size
  admin_username = var.admin_username

  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.nic.id
  ]

  # Bootstrap Nginx, Azure CLI, Prometheus, exporters, and Grafana via cloud-init
  custom_data = base64encode(file("${path.module}/${var.bootstrap_script_path}"))

  ##########################################
  # SSH Public Key
  ##########################################
  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  ##########################################
  # Managed OS Disk
  ##########################################

  os_disk {
    name                 = "${var.name_prefix}-osdisk"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 30
  }

  ##########################################
  # Ubuntu 22.04 LTS Image
  ##########################################

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  ##########################################
  # Runtime Managed Identity
  ##########################################

  identity {
    type = "UserAssigned"

    identity_ids = [
      var.runtime_identity_id
    ]
  }

  ##########################################
  # Boot Diagnostics
  ##########################################

  boot_diagnostics {}

  ##########################################
  # Resource Tags
  ##########################################

  tags = var.tags

  depends_on = [
    azurerm_network_interface_security_group_association.association
  ]
}