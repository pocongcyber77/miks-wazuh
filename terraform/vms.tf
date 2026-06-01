locals {
  cloud_init_common = {
    admin_username      = var.admin_username
    wazuh_version       = var.wazuh_version
    wazuh_installer_tag = var.wazuh_installer_tag
    manager_ip          = var.wazuh_manager_private_ip
  }
}

resource "azurerm_public_ip" "manager" {
  name                = "pip-wazuh-manager"
  location            = azurerm_resource_group.wazuh.location
  resource_group_name = azurerm_resource_group.wazuh.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_public_ip" "agent_web" {
  name                = "pip-agent-webserver"
  location            = azurerm_resource_group.wazuh.location
  resource_group_name = azurerm_resource_group.wazuh.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_public_ip" "agent_app" {
  name                = "pip-agent-appserver"
  location            = azurerm_resource_group.wazuh.location
  resource_group_name = azurerm_resource_group.wazuh.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_interface" "manager" {
  name                = "nic-wazuh-manager"
  location            = azurerm_resource_group.wazuh.location
  resource_group_name = azurerm_resource_group.wazuh.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.manager.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.wazuh_manager_private_ip
    public_ip_address_id          = azurerm_public_ip.manager.id
  }
}

resource "azurerm_network_interface" "agent_web" {
  name                = "nic-agent-webserver"
  location            = azurerm_resource_group.wazuh.location
  resource_group_name = azurerm_resource_group.wazuh.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.agents.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.agent_web_private_ip
    public_ip_address_id          = azurerm_public_ip.agent_web.id
  }
}

resource "azurerm_network_interface" "agent_app" {
  name                = "nic-agent-appserver"
  location            = azurerm_resource_group.wazuh.location
  resource_group_name = azurerm_resource_group.wazuh.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.agents.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.agent_app_private_ip
    public_ip_address_id          = azurerm_public_ip.agent_app.id
  }
}

resource "azurerm_linux_virtual_machine" "manager" {
  name                = "vm-wazuh-manager"
  location            = azurerm_resource_group.wazuh.location
  resource_group_name = azurerm_resource_group.wazuh.name
  size                = "Standard_B2s"
  admin_username      = var.admin_username

  network_interface_ids = [azurerm_network_interface.manager.id]

  os_disk {
    name                 = "osdisk-wazuh-manager"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 64
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  custom_data = base64encode(templatefile("${path.module}/cloud-init/manager.yaml", local.manager_cloud_init_vars))

  tags = { role = "wazuh-manager" }
}

resource "azurerm_linux_virtual_machine" "agent_web" {
  name                = "vm-agent-webserver"
  location            = azurerm_resource_group.wazuh.location
  resource_group_name = azurerm_resource_group.wazuh.name
  size                = "Standard_B1s"
  admin_username      = var.admin_username

  network_interface_ids = [azurerm_network_interface.agent_web.id]

  os_disk {
    name                 = "osdisk-agent-webserver"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 32
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  custom_data = base64encode(templatefile("${path.module}/cloud-init/agent-web.yaml", local.agent_web_cloud_init_vars))

  tags = { role = "wazuh-agent-web" }

  depends_on = [azurerm_linux_virtual_machine.manager]
}

resource "azurerm_linux_virtual_machine" "agent_app" {
  name                = "vm-agent-appserver"
  location            = azurerm_resource_group.wazuh.location
  resource_group_name = azurerm_resource_group.wazuh.name
  size                = "Standard_B1s"
  admin_username      = var.admin_username

  network_interface_ids = [azurerm_network_interface.agent_app.id]

  os_disk {
    name                 = "osdisk-agent-appserver"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 32
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  custom_data = base64encode(templatefile("${path.module}/cloud-init/agent-app.yaml", local.agent_app_cloud_init_vars))

  tags = { role = "wazuh-agent-app" }

  depends_on = [azurerm_linux_virtual_machine.manager]
}
