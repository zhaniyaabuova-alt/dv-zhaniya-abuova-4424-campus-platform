#!/usr/bin/env bash
# Generate strong passwords (>= 15 chars, with a symbol) and store them in SSM Parameter Store.
# Run ONCE after terraform apply. Existing real values are kept unless --force is given.
set -euo pipefail
usage() { echo "usage: $0 [--force]"; exit 2; }
FORCE=no
case "${1:-}" in "") ;; --force) FORCE=yes ;; *) usage ;; esac
source "$(dirname "$0")/env.sh"
need aws openssl

gen() { printf '%s%s' "$(openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | head -c 24)" 'Aa9_'; }

for name in mysql-root-password mysql-admin-password mysql-app-rw-password mysql-app-ro-password \
            mysql-exporter-password grafana-admin-password app-secret-key; do
  current=$(aws ssm get-parameter --name "$SSM_PATH/$name" --with-decryption --query Parameter.Value --output text)
  if [[ "$current" != placeholder* && "$FORCE" == no ]]; then
    echo "keep   $SSM_PATH/$name (already set)"
    continue
  fi
  if [[ "$name" == app-secret-key ]]; then value="$(openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | head -c 48)"; else value="$(gen)"; fi
  aws ssm put-parameter --name "$SSM_PATH/$name" --type SecureString --overwrite --value "$value" >/dev/null
  echo "set    $SSM_PATH/$name"
done
echo "done (values are not printed)"
