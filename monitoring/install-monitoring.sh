#!/usr/bin/env bash
set -euo pipefail

PROM_VERSION="3.17.0"
NODE_VERSION="1.13.1"
BLACKBOX_VERSION="0.30.0"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "$(uname -m)" != "x86_64" ]]; then
  echo "This script expects an x86_64 VM."
  exit 1
fi

if [[ $EUID -ne 0 ]]; then
  echo "Run this script with sudo."
  exit 1
fi

echo "Updating Ubuntu packages..."
apt-get update
apt-get install -y curl wget tar gzip ca-certificates gnupg

echo "Creating monitoring users..."
for account in prometheus node_exporter blackbox_exporter; do
  if ! id "$account" >/dev/null 2>&1; then
    useradd --system --no-create-home --shell /usr/sbin/nologin "$account"
  fi
done

echo "Creating directories..."
install -d -o prometheus -g prometheus /etc/prometheus
install -d -o prometheus -g prometheus /var/lib/prometheus
install -d -o blackbox_exporter -g blackbox_exporter /etc/blackbox_exporter

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Downloading Prometheus..."
wget -q "https://github.com/prometheus/prometheus/releases/download/v${PROM_VERSION}/prometheus-${PROM_VERSION}.linux-amd64.tar.gz" -O "$TMP_DIR/prometheus.tar.gz"
tar -xzf "$TMP_DIR/prometheus.tar.gz" -C "$TMP_DIR"

install -m 0755 "$TMP_DIR/prometheus-${PROM_VERSION}.linux-amd64/prometheus" /usr/local/bin/prometheus
install -m 0755 "$TMP_DIR/prometheus-${PROM_VERSION}.linux-amd64/promtool" /usr/local/bin/promtool

echo "Downloading Node Exporter..."
wget -q "https://github.com/prometheus/node_exporter/releases/download/v${NODE_VERSION}/node_exporter-${NODE_VERSION}.linux-amd64.tar.gz" -O "$TMP_DIR/node-exporter.tar.gz"
tar -xzf "$TMP_DIR/node-exporter.tar.gz" -C "$TMP_DIR"
install -m 0755 "$TMP_DIR/node_exporter-${NODE_VERSION}.linux-amd64/node_exporter" /usr/local/bin/node_exporter

echo "Downloading Blackbox Exporter..."
wget -q "https://github.com/prometheus/blackbox_exporter/releases/download/v${BLACKBOX_VERSION}/blackbox_exporter-${BLACKBOX_VERSION}.linux-amd64.tar.gz" -O "$TMP_DIR/blackbox.tar.gz"
tar -xzf "$TMP_DIR/blackbox.tar.gz" -C "$TMP_DIR"
install -m 0755 "$TMP_DIR/blackbox_exporter-${BLACKBOX_VERSION}.linux-amd64/blackbox_exporter" /usr/local/bin/blackbox_exporter

echo "Installing project configuration..."
install -o prometheus -g prometheus -m 0644 "$SCRIPT_DIR/prometheus/prometheus.yml" /etc/prometheus/prometheus.yml
install -o prometheus -g prometheus -m 0644 "$SCRIPT_DIR/prometheus/alerts.yml" /etc/prometheus/alerts.yml
install -o blackbox_exporter -g blackbox_exporter -m 0644 "$SCRIPT_DIR/blackbox/blackbox.yml" /etc/blackbox_exporter/blackbox.yml

echo "Creating Prometheus service..."
cat > /etc/systemd/system/prometheus.service <<'SERVICE'
[Unit]
Description=Prometheus Monitoring
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus \
  --config.file=/etc/prometheus/prometheus.yml \
  --storage.tsdb.path=/var/lib/prometheus \
  --web.listen-address=127.0.0.1:9090
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE

echo "Creating Node Exporter service..."
cat > /etc/systemd/system/node-exporter.service <<'SERVICE'
[Unit]
Description=Prometheus Node Exporter
Wants=network-online.target
After=network-online.target

[Service]
User=node_exporter
Group=node_exporter
Type=simple
ExecStart=/usr/local/bin/node_exporter --web.listen-address=127.0.0.1:9100
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE

echo "Creating Blackbox Exporter service..."
cat > /etc/systemd/system/blackbox-exporter.service <<'SERVICE'
[Unit]
Description=Prometheus Blackbox Exporter
Wants=network-online.target
After=network-online.target

[Service]
User=blackbox_exporter
Group=blackbox_exporter
Type=simple
ExecStart=/usr/local/bin/blackbox_exporter \
  --config.file=/etc/blackbox_exporter/blackbox.yml \
  --web.listen-address=127.0.0.1:9115
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE

echo "Validating Prometheus configuration..."
promtool check config /etc/prometheus/prometheus.yml

echo "Installing Grafana..."
install -d -m 0755 /etc/apt/keyrings
wget -q -O /etc/apt/keyrings/grafana.gpg https://apt.grafana.com/gpg-full.key
chmod 0644 /etc/apt/keyrings/grafana.gpg

echo "deb [signed-by=/etc/apt/keyrings/grafana.gpg] https://apt.grafana.com stable main" \
  > /etc/apt/sources.list.d/grafana.list

apt-get update
apt-get install -y grafana

echo "Configuring Grafana to listen only on localhost..."
install -d /etc/systemd/system/grafana-server.service.d
cat > /etc/systemd/system/grafana-server.service.d/override.conf <<'SERVICE'
[Service]
Environment="GF_SERVER_HTTP_ADDR=127.0.0.1"
Environment="GF_SERVER_HTTP_PORT=3000"
SERVICE

echo "Creating Grafana Prometheus datasource..."
install -d -o grafana -g grafana /etc/grafana/provisioning/datasources
cat > /etc/grafana/provisioning/datasources/prometheus.yml <<'YAML'
apiVersion: 1
datasources:
  - name: Prometheus
    uid: prometheus
    type: prometheus
    access: proxy
    url: http://127.0.0.1:9090
    isDefault: true
    editable: true
YAML

echo "Creating Grafana dashboard provisioning..."
install -d -o grafana -g grafana /etc/grafana/provisioning/dashboards
cat > /etc/grafana/provisioning/dashboards/founddesk.yml <<'YAML'
apiVersion: 1
providers:
  - name: FoundDesk
    orgId: 1
    folder: FoundDesk
    type: file
    disableDeletion: false
    editable: true
    options:
      path: /var/lib/grafana/dashboards
YAML

install -d -o grafana -g grafana /var/lib/grafana/dashboards
install -o grafana -g grafana -m 0644 "$SCRIPT_DIR/grafana/founddesk-overview.json" /var/lib/grafana/dashboards/founddesk-overview.json

echo "Starting monitoring services..."
systemctl daemon-reload
systemctl enable --now prometheus
systemctl enable --now node-exporter
systemctl enable --now blackbox-exporter
systemctl enable grafana-server
systemctl restart grafana-server

echo
echo "Monitoring installation completed."
echo "Checking service status..."
systemctl --no-pager --full status prometheus node-exporter blackbox-exporter grafana-server || true
EOF