#!/usr/bin/env bash
# Rotate the app_rw MySQL password: new value in SSM -> MySQL -> Kubernetes Secret -> pods restarted.
set -euo pipefail
[[ $# -eq 0 ]] || { echo "usage: $0"; exit 2; }
source "$(dirname "$0")/env.sh"
need aws kubectl openssl
new="$(openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | head -c 24)Aa9_"
# 1) change it in MySQL (password goes in through stdin, not the command line)
printf "ALTER USER 'app_rw'@'10.42.%%' IDENTIFIED BY '%s';\n" "$new" \
  | kubectl -n "$NAMESPACE" exec -i "$MYSQL_POD" -c mysql -- sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot'
# 2) store it in the secret manager
aws ssm put-parameter --name "$SSM_PATH/mysql-app-rw-password" --type SecureString --overwrite --value "$new" >/dev/null
echo "SSM $SSM_PATH/mysql-app-rw-password version: $(aws ssm get-parameter --name "$SSM_PATH/mysql-app-rw-password" --query Parameter.Version --output text)"
# 3) sync to Kubernetes and restart the app (rolling, zero downtime)
"$(dirname "$0")/sync-secrets.sh"
kubectl -n "$NAMESPACE" rollout restart deploy/"$APP_DEPLOY"
kubectl -n "$NAMESPACE" rollout status deploy/"$APP_DEPLOY" --timeout=180s
echo "rotation done"
