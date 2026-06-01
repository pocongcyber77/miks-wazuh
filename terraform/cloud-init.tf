locals {
  repo_root = "${path.module}/.."

  manager_cloud_init_vars = merge(local.cloud_init_common, {
    hostname            = "vm-wazuh-manager"
    install_script_b64  = filebase64("${local.repo_root}/scripts/install-wazuh-manager.sh")
    local_rules_b64     = filebase64("${local.repo_root}/config/wazuh/local_rules.xml")
    active_response_b64 = filebase64("${local.repo_root}/config/wazuh/active-response.xml")
  })

  agent_web_cloud_init_vars = merge(local.cloud_init_common, {
    hostname           = "vm-agent-webserver"
    agent_name         = "vm-agent-webserver"
    with_nginx         = "true"
    install_script_b64 = filebase64("${local.repo_root}/scripts/install-wazuh-agent.sh")
    nginx_script_b64   = filebase64("${local.repo_root}/scripts/setup-nginx-webserver.sh")
  })

  agent_app_cloud_init_vars = merge(local.cloud_init_common, {
    hostname           = "vm-agent-appserver"
    agent_name         = "vm-agent-appserver"
    with_nginx         = "false"
    install_script_b64 = filebase64("${local.repo_root}/scripts/install-wazuh-agent.sh")
  })
}
