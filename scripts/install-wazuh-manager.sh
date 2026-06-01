#!/usr/bin/env bash
# Wazuh manager + indexer + dashboard (all-in-one) — Ubuntu 22.04
set -eu

LOG=/var/log/wazuh-bootstrap.log
exec >>"$LOG" 2>&1

source /etc/wazuh-bootstrap.env 2>/dev/null || true
WAZUH_VERSION="${WAZUH_VERSION:-4.10.3}"
WAZUH_INSTALLER_TAG="${WAZUH_INSTALLER_TAG:-4.10}"
MANAGER_IP="${MANAGER_IP:-10.0.1.4}"

echo "=== Wazuh manager install started $(date -Is) ==="

export DEBIAN_FRONTEND=noninteractive

# All-in-one installer (non-interactive)
# Use a known-good installer URL; validate download (XML error pages break bash)
WAZUH_INSTALLER_TAG="${WAZUH_INSTALLER_TAG:-4.10}"
INSTALLER_URL="https://packages.wazuh.com/${WAZUH_INSTALLER_TAG}/wazuh-install.sh"

cd /tmp
rm -f wazuh-install.sh
curl -fSL --retry 3 --retry-delay 5 -o wazuh-install.sh "${INSTALLER_URL}"

if ! head -1 wazuh-install.sh | grep -q '^#!/bin/bash'; then
  echo "ERROR: wazuh-install.sh download failed (not a bash script). First bytes:"
  head -3 wazuh-install.sh
  exit 1
fi

chmod +x wazuh-install.sh

# -a: all-in-one | -o: overwrite
yes | bash wazuh-install.sh -a -o || bash wazuh-install.sh -a -o

# Custom DDoS rules
if [[ -f /opt/wazuh-bootstrap/local_rules.xml ]]; then
  cp /opt/wazuh-bootstrap/local_rules.xml /var/ossec/etc/rules/local_rules.xml
  chown wazuh:wazuh /var/ossec/etc/rules/local_rules.xml
  chmod 640 /var/ossec/etc/rules/local_rules.xml
fi

# Active response block (insert before closing ossec_config if not present)
if [[ -f /opt/wazuh-bootstrap/active-response.xml ]]; then
  if ! grep -q 'rules_id>100103' /var/ossec/etc/ossec.conf 2>/dev/null; then
    bash /opt/wazuh-bootstrap/deploy-soar-active-response.sh /opt/wazuh-bootstrap/active-response.xml 2>/dev/null || \
    python3 <<'PY'
from pathlib import Path
frag = Path("/opt/wazuh-bootstrap/active-response.xml").read_text()
conf = Path("/var/ossec/etc/ossec.conf")
text = conf.read_text()
if "rules_id>100103" not in text:
    insert = frag.replace("<ossec_config>", "").replace("</ossec_config>", "").strip()
    text = text.replace("</ossec_config>", insert + "\n</ossec_config>", 1)
    conf.write_text(text)
PY
  fi
fi

# Allow agent subnet enrollment
if grep -q '<use_source_ip>' /var/ossec/etc/ossec.conf; then
  sed -i 's/<use_source_ip>no<\/use_source_ip>/<use_source_ip>yes<\/use_source_ip>/' /var/ossec/etc/ossec.conf || true
fi

# Allow agent enrollment from sn-agents without shared password (lab)
if grep -q '<use_password>' /var/ossec/etc/ossec.conf; then
  sed -i 's/<use_password>yes<\/use_password>/<use_password>no<\/use_password>/' /var/ossec/etc/ossec.conf
fi

systemctl restart wazuh-manager wazuh-indexer wazuh-dashboard 2>/dev/null || true
/var/ossec/bin/wazuh-control restart 2>/dev/null || true

# Save dashboard credentials if generated
if [[ -f /root/wazuh-install-files/wazuh-install-summary.txt ]]; then
  cp /root/wazuh-install-files/wazuh-install-summary.txt /home/azureuser/wazuh-install-summary.txt 2>/dev/null || true
  chown azureuser:azureuser /home/azureuser/wazuh-install-summary.txt 2>/dev/null || true
fi

echo "=== Wazuh manager install finished $(date -Is) ==="
echo "Dashboard: https://$(curl -s -H Metadata:true http://169.254.169.254/metadata/instance/network/interface/0/ipv4/ipAddress/0/publicIpAddress?api-version=2021-02-01 | jq -r .ipAddress // \"MANAGER_PUBLIC_IP\")"
