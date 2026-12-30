#!/usr/bin/env bash
set -euo pipefail

if [[ "$#" -ne 4 ]]; then
  echo "Expected storage account, container, release SHA, and managed identity client ID." >&2
  exit 2
fi

storage_account="$1"
container="$2"
release_sha="$3"
identity_client_id="$4"

if [[ ! "$storage_account" =~ ^[a-z0-9]{3,24}$ ||
      ! "$container" =~ ^[a-z0-9-]{3,63}$ ||
      ! "$release_sha" =~ ^[0-9a-f]{40}$ ||
      ! "$identity_client_id" =~ ^[0-9a-fA-F-]{36}$ ]]; then
  echo "Invalid storage account, container, release, or identity value." >&2
  exit 2
fi

work_dir="$(mktemp -d)"
stage_dir=""
previous_release=""
current_link="/var/www/founddesk/current"
release_dir="/var/www/founddesk/releases/${release_sha}"

cleanup() {
  if [[ -n "$stage_dir" && -d "$stage_dir" ]]; then
    rm -rf -- "$stage_dir"
  fi
  rm -rf -- "$work_dir"
}
trap cleanup EXIT

if command -v cloud-init >/dev/null 2>&1; then
  cloud-init status --wait
fi
systemctl enable --now nginx

token_response="$(curl --fail --silent --show-error --noproxy '*' \
  -H 'Metadata: true' \
  --get \
  --data-urlencode 'api-version=2018-02-01' \
  --data-urlencode 'resource=https://storage.azure.com/' \
  --data-urlencode "client_id=${identity_client_id}" \
  'http://169.254.169.254/metadata/identity/oauth2/token')"
storage_token="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["access_token"])' <<< "$token_response")"
unset token_response

blob_base="https://${storage_account}.blob.core.windows.net/${container}/releases/${release_sha}"
request_date="$(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S GMT')"
for file in founddesk.zip founddesk.zip.sha256; do
  curl --fail --silent --show-error --retry 5 --retry-connrefused --retry-delay 2 \
    -H "Authorization: Bearer ${storage_token}" \
    -H "x-ms-date: ${request_date}" \
    -H 'x-ms-version: 2023-11-03' \
    "${blob_base}/${file}" \
    --output "${work_dir}/${file}"
done
unset storage_token

(cd "$work_dir" && sha256sum --check founddesk.zip.sha256)
python3 - "$work_dir/founddesk.zip" "$release_sha" <<'PY'
import json
import sys
from zipfile import ZipFile

archive_path, expected_build = sys.argv[1:]
with ZipFile(archive_path) as archive:
    files = set(archive.namelist())
    required = {
        "index.html",
        "styles.css",
        "app.js",
        "items.js",
        "version.json",
        "health.json",
    }
    if not required <= files:
        raise SystemExit(f"Release is missing site files: {sorted(required - files)}")
    version = json.loads(archive.read("version.json"))
    health = json.loads(archive.read("health.json"))
if version.get("build") != expected_build:
    raise SystemExit("Release build metadata does not match the requested SHA.")
if health.get("status") != "ok" or health.get("service") != "founddesk":
    raise SystemExit("Release health metadata is invalid.")
PY

mkdir -p /var/www/founddesk/releases
stage_dir="$(mktemp -d /var/www/founddesk/releases/.${release_sha}.XXXXXX)"
unzip -q "$work_dir/founddesk.zip" -d "$stage_dir"
chmod -R a+rX "$stage_dir"
if [[ -d "$release_dir" ]]; then
  if ! diff -qr "$stage_dir" "$release_dir"; then
    echo "The existing release directory does not match the verified package." >&2
    exit 1
  fi
  chmod -R a+rX "$release_dir"
  rm -rf -- "$stage_dir"
  stage_dir=""
else
  mv -- "$stage_dir" "$release_dir"
  stage_dir=""
fi

if [[ -L "$current_link" ]]; then
  previous_release="$(readlink -f "$current_link")"
fi

cat > /etc/nginx/sites-available/founddesk <<'NGINX'
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name _;
    root /var/www/founddesk/current;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }
}
NGINX
ln -sfn /etc/nginx/sites-available/founddesk /etc/nginx/sites-enabled/founddesk
rm -f /etc/nginx/sites-enabled/default

if ! nginx -t; then
  echo "Nginx configuration validation failed." >&2
  exit 1
fi

next_link="${current_link}.next"
rm -f "$next_link"
ln -s "$release_dir" "$next_link"
mv -Tf "$next_link" "$current_link"

if ! systemctl reload nginx; then
  if [[ -n "$previous_release" ]]; then
    ln -s "$previous_release" "$next_link"
    mv -Tf "$next_link" "$current_link"
    systemctl reload nginx
    echo "Nginx activation failed; restored the previous FoundDesk release." >&2
  fi
  exit 1
fi

verify_live_release() {
  local expected_build="$1"
  local status

  status="$(curl --silent --show-error --retry 10 --retry-connrefused --retry-delay 2 \
    --output /dev/null --write-out '%{http_code}' http://127.0.0.1/)"
  if [[ "$status" != "200" ]]; then
    echo "FoundDesk homepage returned HTTP ${status}." >&2
    return 1
  fi

  status="$(curl --silent --show-error --retry 10 --retry-connrefused --retry-delay 2 \
    --output "$work_dir/health.json" --write-out '%{http_code}' http://127.0.0.1/health.json)"
  if [[ "$status" != "200" ]]; then
    echo "FoundDesk health endpoint returned HTTP ${status}." >&2
    return 1
  fi

  status="$(curl --silent --show-error --retry 10 --retry-connrefused --retry-delay 2 \
    --output "$work_dir/version.json" --write-out '%{http_code}' http://127.0.0.1/version.json)"
  if [[ "$status" != "200" ]]; then
    echo "FoundDesk version endpoint returned HTTP ${status}." >&2
    return 1
  fi

  python3 - "$work_dir/health.json" "$work_dir/version.json" "$expected_build" <<'PY'
import json
import sys

health_path, version_path, expected_build = sys.argv[1:]
with open(health_path, encoding="utf-8") as file:
    health = json.load(file)
with open(version_path, encoding="utf-8") as file:
    version = json.load(file)
if health.get("status") != "ok" or health.get("service") != "founddesk":
    raise SystemExit("Live health endpoint returned unexpected content.")
if version.get("build") != expected_build:
    raise SystemExit("Live version endpoint does not match the selected release.")
PY
}

if ! verify_live_release "$release_sha"; then
  echo "Live smoke test failed for release ${release_sha}." >&2
  if [[ -n "$previous_release" ]]; then
    ln -s "$previous_release" "$next_link"
    mv -Tf "$next_link" "$current_link"
    systemctl reload nginx
    previous_build="$(basename "$previous_release")"
    if verify_live_release "$previous_build"; then
      echo "Previous FoundDesk release restored and verified." >&2
    else
      echo "Previous FoundDesk release could not be verified after restoration." >&2
    fi
  fi
  exit 1
fi

echo "FOUNDDESK_DEPLOYMENT_VERIFIED build=${release_sha}"
