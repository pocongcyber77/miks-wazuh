#!/usr/bin/env bash
# Deploy SOAR active response (firewall-drop) on Wazuh manager
set -eu

OSSEC_CONF="/var/ossec/etc/ossec.conf"
FRAG="${1:-/opt/wazuh-bootstrap/active-response.xml}"

log() { echo "[SOAR] $*"; }

[[ -f "$OSSEC_CONF" ]] || { log "ERROR: missing $OSSEC_CONF"; exit 1; }
[[ -f "$FRAG" ]] || { log "ERROR: missing $FRAG"; exit 1; }

cp -a "$OSSEC_CONF" "${OSSEC_CONF}.bak.$(date +%Y%m%d%H%M%S)"

export FRAG
python3 <<'PY'
import os
from pathlib import Path
frag_path = Path(os.environ["FRAG"])
frag = frag_path.read_text()
conf = Path("/var/ossec/etc/ossec.conf")
text = conf.read_text()
insert = frag.replace("<ossec_config>", "").replace("</ossec_config>", "").strip()
if "rules_id>100103" not in text and "rules_id>100100" not in text:
    if "</ossec_config>" in text:
        text = text.replace("</ossec_config>", insert + "\n</ossec_config>", 1)
    else:
        text = text.rstrip() + "\n<ossec_config>\n" + insert + "\n</ossec_config>\n"
    conf.write_text(text)
    print("Inserted active-response configuration")
else:
    print("Active-response already present")
PY

log "Validating..."
/var/ossec/bin/wazuh-analysisd -t
log "Restarting wazuh-manager..."
systemctl restart wazuh-manager
sleep 3
systemctl is-active wazuh-manager
grep -E "firewall-drop|rules_id>10010" "$OSSEC_CONF" || true
log "SOAR deploy complete."
