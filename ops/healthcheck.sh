#!/usr/bin/env bash
# Health check: HTTP endpoints through the ingress + Kubernetes state. Non-zero exit if anything is wrong.
set -euo pipefail
[[ $# -le 1 ]] || { echo "usage: $0 [base-url]   default: http://127.0.0.1"; exit 2; }
BASE="${1:-http://127.0.0.1}"
source "$(dirname "$0")/env.sh"
need curl kubectl
fail=0
check() { if "$@" >/dev/null 2>&1; then echo "OK    $*"; else echo "FAIL  $*"; fail=1; fi; }

check curl -fsS --max-time 5 "$BASE/healthz"
check curl -fsS --max-time 5 "$BASE/readyz"
ready=$(kubectl -n "$NAMESPACE" get deploy "$APP_DEPLOY" -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo 0)
if (( ${ready:-0} >= 2 )); then echo "OK    app ready replicas: $ready"; else echo "FAIL  app ready replicas: ${ready:-0} (< 2)"; fail=1; fi
check kubectl -n "$NAMESPACE" exec "$MYSQL_POD" -c mysql -- sh -c 'mysqladmin ping -h 127.0.0.1 -uroot -p"$MYSQL_ROOT_PASSWORD" --silent'
if (( fail )); then
  echo "UNHEALTHY. Next: kubectl -n $NAMESPACE get pods; kubectl -n $NAMESPACE logs deploy/$APP_DEPLOY; kubectl -n $NAMESPACE describe pod <pod>"
  exit 1
fi
echo "HEALTHY"
