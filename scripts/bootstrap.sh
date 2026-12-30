#!/bin/bash
set -euo pipefail

# Update package information
apt-get update -y

# Install required basic packages
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  nginx \
  curl \
  unzip \
  ca-certificates

# Enable and start Nginx
systemctl enable nginx
systemctl restart nginx

# Prepare FoundDesk release directories
mkdir -p /var/www/founddesk/releases
mkdir -p /var/www/founddesk/shared

# Create a temporary health-check file
mkdir -p /var/www/html
echo '{"status":"bootstrap-ready"}' > /var/www/html/health.json

echo "FOUNDDESK_BOOTSTRAP_COMPLETE"