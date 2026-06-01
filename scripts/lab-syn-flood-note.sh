#!/usr/bin/env bash
# SYN flood requires root + hping3 on attacker VM — documentation helper only
cat <<'DOC'
SYN flood lab (Phase 2 in Architecture.md sequence diagram):

  On a separate attacker VM (NOT the Wazuh manager):
    sudo apt install hping3
    sudo hping3 -S -p 80 --flood <agent_webserver_public_ip>

  Expected logs on agent:
    /var/log/kern.log — "possible SYN flood" / TCP backlog messages
    Wazuh rule 100002 (level 12)

  Mitigation:
    Rule 100004 correlation may trigger firewall-drop active response.

  Azure NSG still allows TCP 80 to agent; active response uses iptables on the agent host.
DOC
