#!/usr/bin/env bash
# Run from workstation after terraform apply — checks health and prints access info
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="$ROOT/terraform"

cd "$TF_DIR"

if ! command -v terraform >/dev/null 2>&1; then
  echo "terraform not found in PATH"
  exit 1
fi

MGR_IP=$(terraform output -raw wazuh_manager_public_ip)
WEB_IP=$(terraform output -raw agent_webserver_public_ip)
APP_IP=$(terraform output -raw agent_appserver_public_ip)
USER="${AZURE_USER:-azureuser}"

echo "=== Wazuh SIEM deployment outputs ==="
terraform output

echo ""
echo "=== Connectivity checks ==="
for ip in "$MGR_IP" "$WEB_IP" "$APP_IP"; do
  if timeout 5 bash -c "echo >/dev/tcp/${ip}/22" 2>/dev/null; then
    echo "SSH OK: $ip"
  else
    echo "SSH pending/unreachable: $ip (VM may still be bootstrapping)"
  fi
done

echo ""
echo "=== Manager bootstrap log (last 15 lines) ==="
ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 "${USER}@${MGR_IP}" \
  'sudo tail -15 /var/log/wazuh-bootstrap.log 2>/dev/null || echo "Bootstrap not started yet"' || true

echo ""
echo "Dashboard: https://${MGR_IP}"
echo "Install summary on manager: ssh ${USER}@${MGR_IP} 'sudo cat /root/wazuh-install-files/wazuh-install-summary.txt 2>/dev/null || cat ~/wazuh-install-summary.txt'"
