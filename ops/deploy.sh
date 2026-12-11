#!/usr/bin/env bash
# Deploy (or roll back to) an image tag that exists in ECR.
#   ops/deploy.sh <tag> [version]      e.g. ops/deploy.sh 1a2b3c4   or   ops/deploy.sh v1.0.0
set -euo pipefail
[[ $# -ge 1 && $# -le 2 ]] || { echo "usage: $0 <image-tag> [app-version]"; exit 2; }
TAG="$1"; VERSION="${2:-$1}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/ops/env.sh"
need aws kubectl
REG=$(ecr_registry); IMAGE="$REG/$ECR_REPO_NAME:$TAG"
aws ecr describe-images --repository-name "$ECR_REPO_NAME" --image-ids imageTag="$TAG" >/dev/null || die "no image $IMAGE in ECR"
SHA=$(aws ecr describe-images --repository-name "$ECR_REPO_NAME" --image-ids imageTag="$TAG" --query 'imageDetails[0].imageTags' --output text | tr '\t' '\n' | grep -v '^v' | head -1 || true)

kubectl get ns "$NAMESPACE" >/dev/null 2>&1 || kubectl create ns "$NAMESPACE"
# ECR login tokens live 12 h: refresh the pull secret on every deploy
kubectl -n "$NAMESPACE" create secret docker-registry ecr-pull --docker-server="$REG" --docker-username=AWS \
  --docker-password="$(aws ecr get-login-password)" --dry-run=client -o yaml | kubectl apply -f - >/dev/null

kubectl kustomize "$ROOT/k8s" \
  | sed -e "s#IMAGE_PLACEHOLDER#$IMAGE#" -e "s#VERSION_PLACEHOLDER#\"$VERSION\"#" -e "s#SHA_PLACEHOLDER#\"${SHA:-$TAG}\"#" \
  | kubectl apply -f -
kubectl -n "$NAMESPACE" annotate deploy "$APP_DEPLOY" kubernetes.io/change-cause="deploy $TAG ($(date -u +%FT%TZ))" --overwrite >/dev/null
kubectl -n "$NAMESPACE" rollout status sts/"$MYSQL_STS" --timeout=300s
kubectl -n "$NAMESPACE" rollout status deploy/"$APP_DEPLOY" --timeout=300s
kubectl -n "$NAMESPACE" get deploy "$APP_DEPLOY" -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
