resource "azurerm_resource_group" "wazuh" {
  name     = var.resource_group_name
  location = var.location
}
