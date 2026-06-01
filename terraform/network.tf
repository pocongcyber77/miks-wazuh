resource "azurerm_virtual_network" "wazuh" {
  name                = "vnet-wazuh"
  location            = azurerm_resource_group.wazuh.location
  resource_group_name = azurerm_resource_group.wazuh.name
  address_space       = ["10.0.0.0/16"]
}

resource "azurerm_subnet" "manager" {
  name                 = "sn-manager"
  resource_group_name  = azurerm_resource_group.wazuh.name
  virtual_network_name = azurerm_virtual_network.wazuh.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_subnet" "agents" {
  name                 = "sn-agents"
  resource_group_name  = azurerm_resource_group.wazuh.name
  virtual_network_name = azurerm_virtual_network.wazuh.name
  address_prefixes     = ["10.0.2.0/24"]
}
