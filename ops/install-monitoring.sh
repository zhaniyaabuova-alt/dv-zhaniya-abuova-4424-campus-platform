#!/usr/bin/env bash
# Install Prometheus + Grafana + Alertmanager (kube-prometheus-stack), then my ServiceMonitors,
# alert rules and dashboard. Grafana URL: http://grafana.<elastic-ip>.nip.io
set -euo pipefail
[[ $# -eq 1 ]] || { echo "usage: $0 <elastic-ip>"; exit 2; }
IP="$1"; ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/ops/env.sh"
need helm kubectl
kubectl get secret -n monitoring "$PREFIX-grafana-admin" >/dev/null || die "run ops/sync-secrets.sh first"
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null
helm repo update >/dev/null
helm upgrade --install mon prometheus-community/kube-prometheus-stack -n monitoring \
  -f "$ROOT/monitoring/kube-prometheus-stack-values.yaml" \
  --set grafana.ingress.enabled=true --set "grafana.ingress.hosts[0]=grafana.$IP.nip.io" \
  --wait --timeout 10m
kubectl apply -k "$ROOT/k8s/monitoring"
echo "Grafana: http://grafana.$IP.nip.io  (user admin, password in SSM $SSM_PATH/grafana-admin-password)"
