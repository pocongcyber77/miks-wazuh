#!/usr/bin/env bash
# Enable active response on Wazuh agent (required for location=local firewall-drop)
set -eu

OSSEC_CONF="/var/ossec/etc/ossec.conf"

if grep -q '<disabled>no</disabled>' "$OSSEC_CONF" 2>/dev/null && \
   grep -B5 'active-response' "$OSSEC_CONF" | grep -q 'disabled'; then
  echo "[SOAR] Agent active-response already enabled"
else
  if ! grep -q '<active-response>' "$OSSEC_CONF"; then
    sed -i 's|</ossec_config>|  <active-response>\n    <disabled>no</disabled>\n  </active-response>\n</ossec_config>|' "$OSSEC_CONF"
    echo "[SOAR] Added active-response block to agent"
  else
    sed -i 's|<disabled>yes</disabled>|<disabled>no</disabled>|g' "$OSSEC_CONF" || true
    echo "[SOAR] Set active-response disabled=no"
  fi
fi

test -x /var/ossec/active-response/bin/firewall-drop && echo "[SOAR] firewall-drop executable: OK" || \
  echo "[SOAR] WARN: firewall-drop not found — reinstall wazuh-agent"

/var/ossec/bin/wazuh-agentd -t
systemctl restart wazuh-agent
systemctl is-active wazuh-agent
echo "[SOAR] Agent ready for active response"
