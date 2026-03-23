resource "azurerm_resource_group" "rg1" {
  name     = "vkp-rg1"
  location = "Canada Central"
}



resource "azurerm_storage_account" "stg" {
  depends_on               = [azurerm_resource_group.rg1]
  name                     = "vkpstg12345"
  resource_group_name      = azurerm_resource_group.rg1.name
  location                 = azurerm_resource_group.rg1.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
}



resource "azurerm_virtual_network" "vnet" {
  depends_on          = [azurerm_resource_group.rg1]
  name                = "vkp_vnet1"
  resource_group_name = azurerm_resource_group.rg1.name
  location            = azurerm_resource_group.rg1.location
  address_space       = ["10.0.0.0/16"]
}



resource "azurerm_subnet" "subnet" {
  depends_on           = [azurerm_resource_group.rg1, azurerm_virtual_network.vnet]
  name                 = "vkp_subnet1"
  resource_group_name  = azurerm_resource_group.rg1.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}



resource "azurerm_public_ip" "pip" {
    depends_on = [ azurerm_resource_group.rg1 ]
  name                = "vkp_pip1"
  resource_group_name = azurerm_resource_group.rg1.name
  location            = azurerm_resource_group.rg1.location
  allocation_method   = "Static"
}

resource "azurerm_network_interface" "nic" {
  depends_on          = [azurerm_resource_group.rg1]
  name                = "vkp_nic1"
  location            = azurerm_resource_group.rg1.location
  resource_group_name = azurerm_resource_group.rg1.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.pip.id
  }
}



resource "azurerm_network_security_group" "nsg" {
    depends_on = [ azurerm_resource_group.rg1 ]
  name                = "vkp_nsg1"
  location            = azurerm_resource_group.rg1.location
  resource_group_name = azurerm_resource_group.rg1.name

  security_rule {
    name                       = "test123"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}



resource "azurerm_network_interface_security_group_association" "nsg_attach" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}


resource "azurerm_linux_virtual_machine" "vm" {
    depends_on = [ azurerm_resource_group.rg1, azurerm_subnet.subnet,azurerm_network_interface.nic ]
  name                = "vkpvm1"
  resource_group_name = azurerm_resource_group.rg1.name
  location            = azurerm_resource_group.rg1.location
  size                = "Standard_D2s_v3"
  admin_username      = "vkp_adminuser"
  admin_password      = "vkp_Password123!"
  network_interface_ids = [
    azurerm_network_interface.nic.id,
  ]
  disable_password_authentication = false

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }
}