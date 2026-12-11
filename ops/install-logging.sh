#!/usr/bin/env bash
# Install Fluent Bit as a DaemonSet that ships all pod logs to CloudWatch Logs (/dv-zhaniya-abuova-4424/k8s).
set -euo pipefail
[[ $# -eq 0 ]] || { echo "usage: $0"; exit 2; }
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/ops/env.sh"
need helm kubectl
helm repo add fluent https://fluent.github.io/helm-charts >/dev/null
helm repo update >/dev/null
helm upgrade --install fluent-bit fluent/fluent-bit -n logging --create-namespace \
  -f "$ROOT/monitoring/fluent-bit-values.yaml" --wait --timeout 5m
kubectl -n logging get pods
