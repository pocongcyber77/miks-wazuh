# Deploy SOAR active response to manager + agents (run from Windows PowerShell)
param(
  [string]$SshKey = "$env:USERPROFILE\.ssh\wazuh-azure",
  [string]$ManagerIp = "4.193.177.161",
  [string]$WebIp = "20.212.116.217",
  [string]$AppIp = "4.193.174.166",
  [string]$User = "azureuser"
)

$ErrorActionPreference = "Stop"
$Root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

$ssh = @("-i", $SshKey, "-o", "StrictHostKeyChecking=accept-new")

Write-Host "=== Deploy SOAR: upload scripts ===" -ForegroundColor Cyan
scp.exe @ssh `
  (Join-Path $Root "config\wazuh\active-response.xml") `
  "${User}@${ManagerIp}:/tmp/active-response.xml"
scp.exe @ssh `
  (Join-Path $Root "scripts\deploy-soar-active-response.sh") `
  (Join-Path $Root "scripts\deploy-soar-agent-enable.sh") `
  "${User}@${ManagerIp}:/tmp/"

Write-Host "=== Manager: SOAR active response ===" -ForegroundColor Cyan
ssh.exe @ssh "${User}@${ManagerIp}" @'
sudo cp /tmp/active-response.xml /opt/wazuh-bootstrap/active-response.xml
sudo sed -i 's/\r$//' /tmp/deploy-soar-active-response.sh /tmp/deploy-soar-agent-enable.sh 2>/dev/null || true
sudo bash /tmp/deploy-soar-active-response.sh /opt/wazuh-bootstrap/active-response.xml
'@

Write-Host "=== Agents: enable active response ===" -ForegroundColor Cyan
foreach ($ip in @($WebIp, $AppIp)) {
  scp.exe @ssh (Join-Path $Root "scripts\deploy-soar-agent-enable.sh") "${User}@${ip}:/tmp/"
  ssh.exe @ssh "${User}@${ip}" "sudo sed -i 's/\r$//' /tmp/deploy-soar-agent-enable.sh; sudo bash /tmp/deploy-soar-agent-enable.sh"
}

Write-Host "=== Verify agents on manager ===" -ForegroundColor Cyan
ssh.exe @ssh "${User}@${ManagerIp}" "sudo /var/ossec/bin/agent_control -l"

Write-Host ""
Write-Host "SOAR deploy done. Test mitigation:" -ForegroundColor Green
Write-Host "  1. Invoke-WebRequest loop http://${WebIp}/"
Write-Host "  2. Check alert rule 100103 on dashboard"
Write-Host "  3. ssh ${User}@${WebIp} 'sudo tail -20 /var/ossec/logs/active-responses.log'"
