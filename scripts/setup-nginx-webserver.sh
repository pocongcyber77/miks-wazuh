#!/usr/bin/env bash
# Nginx demo site on vm-agent-webserver — Architecture.md
set -eu

export DEBIAN_FRONTEND=noninteractive

mkdir -p /var/www/html
cat > /var/www/html/index.html <<'HTML'
<!DOCTYPE html>
<html lang="en">
<head><meta charset="utf-8"><title>Wazuh Lab — Web Server</title></head>
<body>
  <h1>vm-agent-webserver</h1>
  <p>MIKS monitoring lab — nginx access logs forwarded to Wazuh.</p>
</body>
</html>
HTML

cat > /etc/nginx/sites-available/default <<'NGINX'
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    root /var/www/html;
    index index.html;
    access_log /var/log/nginx/access.log combined;
    error_log  /var/log/nginx/error.log warn;
    location / {
        try_files $uri $uri/ =404;
    }
}
NGINX

ln -sf /etc/nginx/sites-available/default /etc/nginx/sites-enabled/default
nginx -t
systemctl enable nginx
systemctl restart nginx

echo "Nginx ready on port 80"
