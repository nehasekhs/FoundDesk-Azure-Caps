#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

terraform init \
  -input=false \
  -reconfigure \
  -backend-config=backend.tfbackend

terraform validate
terraform plan -input=false -out=tfplan
terraform apply -input=false -auto-approve tfplan
