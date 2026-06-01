variable "location" {
  description = "Azure region"
  type        = string
  default     = "southeastasia"
}

variable "resource_group_name" {
  description = "Resource group name"
  type        = string
  default     = "rg-wazuh-siem"
}

variable "admin_username" {
  description = "Linux admin username on all VMs"
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key" {
  description = "SSH public key for VM login (contents of id_rsa.pub)"
  type        = string
}

variable "wazuh_manager_private_ip" {
  description = "Static private IP for Wazuh manager"
  type        = string
  default     = "10.0.1.4"
}

variable "agent_web_private_ip" {
  description = "Static private IP for web server agent"
  type        = string
  default     = "10.0.2.4"
}

variable "agent_app_private_ip" {
  description = "Static private IP for app server agent"
  type        = string
  default     = "10.0.2.5"
}

variable "wazuh_version" {
  description = "Wazuh stack version tag for install scripts"
  type        = string
  default     = "4.10.3"
}

variable "wazuh_installer_tag" {
  description = "Wazuh install script path tag (packages.wazuh.com/<tag>/wazuh-install.sh)"
  type        = string
  default     = "4.10"
}
