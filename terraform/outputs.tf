output "resource_group" {
  value = azurerm_resource_group.wazuh.name
}

output "wazuh_manager_public_ip" {
  description = "SSH and Wazuh Dashboard (HTTPS)"
  value       = azurerm_public_ip.manager.ip_address
}

output "agent_webserver_public_ip" {
  description = "Nginx HTTP target for lab attacks"
  value       = azurerm_public_ip.agent_web.ip_address
}

output "agent_appserver_public_ip" {
  value = azurerm_public_ip.agent_app.ip_address
}

output "wazuh_manager_private_ip" {
  value = var.wazuh_manager_private_ip
}

output "dashboard_url" {
  value = "https://${azurerm_public_ip.manager.ip_address}"
}

output "ssh_manager" {
  value = "ssh ${var.admin_username}@${azurerm_public_ip.manager.ip_address}"
}

output "ssh_agent_web" {
  value = "ssh ${var.admin_username}@${azurerm_public_ip.agent_web.ip_address}"
}

output "ssh_agent_app" {
  value = "ssh ${var.admin_username}@${azurerm_public_ip.agent_app.ip_address}"
}

output "post_deploy_note" {
  value = <<-EOT
    First boot installs Wazuh via cloud-init (15–30 min). Monitor:
      ssh ${var.admin_username}@${azurerm_public_ip.manager.ip_address} 'sudo tail -f /var/log/wazuh-bootstrap.log'
    Then run: ./scripts/post-deploy.sh (from your workstation with Terraform outputs)
  EOT
}
