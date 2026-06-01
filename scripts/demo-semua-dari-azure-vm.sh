#!/usr/bin/env bash
# Demo Wazuh SIEM + SOAR — SEMUA dijalankan di VM Linux Azure (bukan Windows).
# Pakai: Azure Portal → VM → Run command → RunShellScript → paste bagian yang sesuai VM.
set -eu

MANAGER_PRIVATE="10.0.1.4"
WEB_PRIVATE="10.0.2.4"
WEB_PUBLIC="http://20.212.116.217"
BOOTSTRAP="/opt/wazuh-bootstrap"

log() { echo "=== $* ==="; }

# ---------- Hanya di vm-wazuh-manager ----------
manager_checks() {
  log "Manager: layanan Wazuh"
  systemctl is-active wazuh-manager wazuh-indexer wazuh-dashboard

  log "Manager: daftar agent"
  /var/ossec/bin/agent_control -l

  log "Manager: validasi rules"
  /var/ossec/bin/wazuh-analysisd -t 2>&1 | tail -5
}

manager_deploy_soar() {
  log "Manager: deploy SOAR active-response"
  if [[ -x /opt/wazuh-bootstrap/deploy-soar-active-response.sh ]]; then
    bash /opt/wazuh-bootstrap/deploy-soar-active-response.sh
  elif [[ -f "${BOOTSTRAP}/active-response.xml" ]]; then
    bash -s "${BOOTSTRAP}/active-response.xml" <<'DEPLOY'
set -eu
FRAG="${1:-/opt/wazuh-bootstrap/active-response.xml}"
OSSEC_CONF="/var/ossec/etc/ossec.conf"
cp -a "$OSSEC_CONF" "${OSSEC_CONF}.bak.$(date +%Y%m%d%H%M%S)"
export FRAG
python3 <<'PY'
import os
from pathlib import Path
frag = Path(os.environ["FRAG"]).read_text()
conf = Path("/var/ossec/etc/ossec.conf")
text = conf.read_text()
insert = frag.replace("<ossec_config>", "").replace("</ossec_config>", "").strip()
if "rules_id>100103" not in text and "rules_id>100100" not in text:
    text = text.replace("</ossec_config>", insert + "\n</ossec_config>", 1)
    conf.write_text(text)
    print("Inserted active-response")
else:
    print("Already present")
PY
/var/ossec/bin/wazuh-analysisd -t
systemctl restart wazuh-manager
systemctl is-active wazuh-manager
DEPLOY
  else
  echo "ERROR: ${BOOTSTRAP}/active-response.xml tidak ada. Copy dari repo atau re-bootstrap."
  exit 1
  fi
  grep -E "firewall-drop|rules_id>10010" /var/ossec/etc/ossec.conf | head -10 || true
}

# ---------- Hanya di vm-agent-webserver atau vm-agent-appserver ----------
agent_enable_soar() {
  log "Agent: enable active response"
  if [[ -x /opt/wazuh-bootstrap/deploy-soar-agent-enable.sh ]]; then
    bash /opt/wazuh-bootstrap/deploy-soar-agent-enable.sh
  else
    OSSEC_CONF="/var/ossec/etc/ossec.conf"
    if ! grep -q '<active-response>' "$OSSEC_CONF"; then
      sed -i 's|</ossec_config>|  <active-response>\n    <disabled>no</disabled>\n  </active-response>\n</ossec_config>|' "$OSSEC_CONF"
    else
      sed -i 's|<disabled>yes</disabled>|<disabled>no</disabled>|g' "$OSSEC_CONF" || true
    fi
    /var/ossec/bin/wazuh-agentd -t
    systemctl restart wazuh-agent
    systemctl is-active wazuh-agent
  fi
  test -x /var/ossec/active-response/bin/firewall-drop && echo "firewall-drop: OK"
}

# ---------- Di manager ATAU appserver (penyerang simulasi) ----------
simulate_http_flood() {
  local target="${1:-http://${WEB_PRIVATE}/}"
  log "Simulasi HTTP flood ke ${target}"
  for i in $(seq 1 200); do
    curl -s -o /dev/null -w "" --connect-timeout 3 "$target" || true
  done
  echo "Selesai 200 request. Tunggu 60-120 detik, cek Dashboard dan log di web agent."
}

# ---------- Hanya di vm-agent-webserver ----------
web_baseline() {
  log "Web: baseline HTTP"
  curl -s -o /dev/null -w "HTTP %{http_code}\n" http://127.0.0.1/
}

web_soar_proof() {
  log "Web: active-responses.log"
  tail -30 /var/ossec/logs/active-responses.log 2>/dev/null || echo "(log kosong — jalankan flood dulu)"
  echo ""
  log "Web: iptables INPUT"
  iptables -L INPUT -n -v | head -15
}

web_unblock_ip() {
  local ip="${1:-}"
  if [[ -z "$ip" ]]; then
    echo "Usage: unblock <IP_PENYERANG>"
    return 1
  fi
  iptables -D INPUT -s "$ip" -j DROP 2>/dev/null || true
  echo "Coba hapus DROP untuk $ip"
  iptables -L INPUT -n -v | head -10
}

case "${1:-help}" in
  manager-check)     manager_checks ;;
  manager-soar)      manager_deploy_soar ;;
  agent-soar)        agent_enable_soar ;;
  flood)             simulate_http_flood "${2:-http://${WEB_PRIVATE}/}" ;;
  web-baseline)      web_baseline ;;
  web-proof)         web_soar_proof ;;
  web-unblock)       web_unblock_ip "$2" ;;
  help|*)
    echo "Jalankan di VM Azure (Run command). Contoh:"
    echo "  manager-check | manager-soar | agent-soar | flood | web-baseline | web-proof | web-unblock <IP>"
    ;;
esac
