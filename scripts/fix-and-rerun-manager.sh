#!/bin/bash
# Run ON the manager VM after SSH login (fixes CRLF + reruns Wazuh install)
set -eu
sudo sed -i 's/\r$//' /opt/wazuh-bootstrap/*.sh 2>/dev/null || true
sudo truncate -s 0 /var/log/wazuh-bootstrap.log
sudo /bin/bash /opt/wazuh-bootstrap/install-manager.sh
