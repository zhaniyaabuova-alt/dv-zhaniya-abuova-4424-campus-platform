#!/usr/bin/env bash
# Prove least privilege: app_ro cannot INSERT, app_rw cannot DROP TABLE, and MySQL rejects a weak password.
# Runs a throw-away mysql client pod inside the cluster (the users may connect only from 10.42.0.0/16).
set -euo pipefail
[[ $# -eq 0 ]] || { echo "usage: $0"; exit 2; }
source "$(dirname "$0")/env.sh"
need kubectl jq
H="$PREFIX-mysql"; S="$PREFIX-mysql-secrets"
read -r -d '' SCRIPT <<SH || true
echo "== app_ro: SELECT works";              MYSQL_PWD=\$RO mysql -h $H -uapp_ro campus -e "SELECT COUNT(*) AS items FROM items"
echo "== app_ro: INSERT must be DENIED";     MYSQL_PWD=\$RO mysql -h $H -uapp_ro campus -e "INSERT INTO items(title,description,created_at) VALUES('x','',NOW())" 2>&1 || true
echo "== app_rw: INSERT works";              MYSQL_PWD=\$RW mysql -h $H -uapp_rw campus -e "INSERT INTO items(title,description,created_at) VALUES('roles-test','',NOW()); SELECT ROW_COUNT() AS inserted"
echo "== app_rw: DROP TABLE must be DENIED"; MYSQL_PWD=\$RW mysql -h $H -uapp_rw campus -e "DROP TABLE items" 2>&1 || true
echo "== grants of app_rw and app_ro";       MYSQL_PWD=\$RW mysql -h $H -uapp_rw -e "SHOW GRANTS"; MYSQL_PWD=\$RO mysql -h $H -uapp_ro -e "SHOW GRANTS"
echo "== policy in DB";                      MYSQL_PWD=\$AD mysql -h $H -uadmin -e "SELECT @@validate_password.length AS min_length, @@validate_password.policy AS policy, @@validate_password.special_char_count AS symbols"
echo "== weak password must be REJECTED";    MYSQL_PWD=\$AD mysql -h $H -uadmin -e "ALTER USER CURRENT_USER() IDENTIFIED BY 'weakpass123'" 2>&1 || true
SH
OVR=$(jq -n --arg s "$SCRIPT" --arg sec "$S" '{spec:{containers:[{name:"roles-test",image:"mysql:8.4.6",command:["bash","-c",$s],
  env:[{name:"RW",valueFrom:{secretKeyRef:{name:$sec,key:"MYSQL_APP_RW_PASSWORD"}}},
       {name:"RO",valueFrom:{secretKeyRef:{name:$sec,key:"MYSQL_APP_RO_PASSWORD"}}},
       {name:"AD",valueFrom:{secretKeyRef:{name:$sec,key:"MYSQL_ADMIN_PASSWORD"}}}]}]}}')
kubectl -n "$NAMESPACE" delete pod roles-test --ignore-not-found >/dev/null
kubectl -n "$NAMESPACE" run roles-test --restart=Never --image=mysql:8.4.6 --labels="app=$PREFIX-db-client" --overrides="$OVR" >/dev/null
kubectl -n "$NAMESPACE" wait pod/roles-test --for=jsonpath='{.status.phase}'=Succeeded --timeout=120s >/dev/null || true
kubectl -n "$NAMESPACE" logs roles-test
kubectl -n "$NAMESPACE" delete pod roles-test >/dev/null
