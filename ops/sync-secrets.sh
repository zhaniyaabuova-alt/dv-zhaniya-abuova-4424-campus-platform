#!/usr/bin/env bash
# Sync step: SSM Parameter Store (SecureString) -> Kubernetes Secrets.
# Runs on the node (instance role) or in the CD job on the self-hosted runner.
# Values go through files in a private temp dir, never through the command line or logs.
set -euo pipefail
[[ $# -eq 0 ]] || { echo "usage: $0"; exit 2; }
source "$(dirname "$0")/env.sh"
need aws kubectl

tmp=$(mktemp -d); chmod 700 "$tmp"; trap 'rm -rf "$tmp"' EXIT
get() { aws ssm get-parameter --name "$SSM_PATH/$1" --with-decryption --query Parameter.Value --output text | tr -d "\n" > "$tmp/$2"
        [[ $(cat "$tmp/$2") != placeholder* ]] || die "$SSM_PATH/$1 is still a placeholder: run ops/init-secrets.sh"; }

kubectl get ns "$NAMESPACE" >/dev/null 2>&1 || kubectl create ns "$NAMESPACE"
kubectl get ns monitoring   >/dev/null 2>&1 || kubectl create ns monitoring

mkdir "$tmp/mysql" "$tmp/app" "$tmp/graf"
get mysql-root-password     mysql/MYSQL_ROOT_PASSWORD
get mysql-admin-password    mysql/MYSQL_ADMIN_PASSWORD
get mysql-app-rw-password   mysql/MYSQL_APP_RW_PASSWORD
get mysql-app-ro-password   mysql/MYSQL_APP_RO_PASSWORD
get mysql-exporter-password mysql/MYSQL_EXPORTER_PASSWORD
cp "$tmp/mysql/MYSQL_APP_RW_PASSWORD" "$tmp/app/DB_PASSWORD"
get app-secret-key          app/SECRET_KEY
get grafana-admin-password  graf/admin-password
printf 'admin' > "$tmp/graf/admin-user"

kubectl -n "$NAMESPACE" create secret generic "$PREFIX-mysql-secrets" --from-file="$tmp/mysql" --dry-run=client -o yaml | kubectl apply -f -
kubectl -n "$NAMESPACE" create secret generic "$PREFIX-app-secrets"   --from-file="$tmp/app"   --dry-run=client -o yaml | kubectl apply -f -
kubectl -n monitoring   create secret generic "$PREFIX-grafana-admin" --from-file="$tmp/graf"  --dry-run=client -o yaml | kubectl apply -f -
echo "secrets synced from SSM $SSM_PATH/* at $(date -u +%FT%TZ)"
