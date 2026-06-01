#!/usr/bin/env bash
# Wazuh agent install and enrollment — Ubuntu 22.04
set -eu

LOG=/var/log/wazuh-bootstrap.log
exec >>"$LOG" 2>&1

source /etc/wazuh-bootstrap.env
WAZUH_VERSION="${WAZUH_VERSION:-4.10.3}"
WAZUH_REPO_TAG="${WAZUH_REPO_TAG:-4.x}"
MANAGER_IP="${MANAGER_IP:?MANAGER_IP required}"
AGENT_NAME="${AGENT_NAME:-$(hostname)}"
WITH_NGINX="${WITH_NGINX:-false}"

echo "=== Wazuh agent install ($AGENT_NAME) started $(date -Is) ==="

export DEBIAN_FRONTEND=noninteractive

# Wait for manager API / authd
for i in $(seq 1 60); do
  if timeout 3 bash -c "echo >/dev/tcp/${MANAGER_IP}/1515" 2>/dev/null; then
    echo "Manager port 1515 reachable"
    break
  fi
  echo "Waiting for manager ($i/60)..."
  sleep 30
done

curl -fsSL "https://packages.wazuh.com/key/GPG-KEY-WAZUH" | gpg --no-default-keyring --keyring gnupg-ring:/usr/share/keyrings/wazuh.gpg --import
chmod 644 /usr/share/keyrings/wazuh.gpg
cat > /etc/apt/sources.list.d/wazuh.list <<EOF
deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/${WAZUH_REPO_TAG}/apt/ stable main
EOF
apt-get update -qq
apt-get install -y wazuh-agent

# Point agent to manager
sed -i "s/<address>.*<\/address>/<address>${MANAGER_IP}<\/address>/" /var/ossec/etc/ossec.conf
sed -i "s/<name>.*<\/name>/<name>${AGENT_NAME}<\/name>/" /var/ossec/etc/ossec.conf || true

# Web server: extra log sources
if [[ "$WITH_NGINX" == "true" ]] && [[ -f /opt/wazuh-bootstrap/agent-logcollector.xml ]]; then
  :
elif [[ "$WITH_NGINX" == "true" ]]; then
  cat >> /var/ossec/etc/ossec.conf <<'EOF'

  <localfile>
    <log_format>apache</log_format>
    <location>/var/log/nginx/access.log</location>
  </localfile>
  <localfile>
    <log_format>apache</log_format>
    <location>/var/log/nginx/error.log</location>
  </localfile>
EOF
fi

# App server: dpkg.log
if [[ "$WITH_NGINX" != "true" ]]; then
  if ! grep -q dpkg.log /var/ossec/etc/ossec.conf; then
    cat >> /var/ossec/etc/ossec.conf <<'EOF'

  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/dpkg.log</location>
  </localfile>
EOF
  fi
fi

# Syscheck paths per architecture
if ! grep -q '/usr/sbin' /var/ossec/etc/ossec.conf; then
  sed -i 's|<directories>/etc,/usr/bin,/usr/sbin</directories>|<directories check_all="yes">/etc,/usr/bin,/usr/sbin</directories>|' /var/ossec/etc/ossec.conf 2>/dev/null || true
fi

# Register with manager (authd / port 1515)
/var/ossec/bin/agent-auth -m "${MANAGER_IP}" -A "${AGENT_NAME}" || true

systemctl daemon-reload
systemctl enable wazuh-agent
systemctl restart wazuh-agent

echo "=== Wazuh agent install finished $(date -Is) ==="
