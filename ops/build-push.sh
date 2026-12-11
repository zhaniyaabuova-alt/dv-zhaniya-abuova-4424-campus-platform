#!/usr/bin/env bash
# Build the image and push it to ECR with an immutable tag (git SHA or semver). Never "latest".
set -euo pipefail
[[ $# -eq 1 ]] || { echo "usage: $0 <tag>   e.g. $0 \$(git rev-parse --short HEAD)"; exit 2; }
TAG="$1"
source "$(dirname "$0")/env.sh"
need aws docker
REG=$(ecr_registry); IMAGE="$REG/$ECR_REPO_NAME:$TAG"
aws ecr get-login-password | docker login --username AWS --password-stdin "$REG" >/dev/null
if aws ecr describe-images --repository-name "$ECR_REPO_NAME" --image-ids imageTag="$TAG" >/dev/null 2>&1; then
  echo "image $IMAGE already exists (tags are immutable), skipping build"; exit 0
fi
docker build -t "$IMAGE" "$(dirname "$0")/.."
docker push "$IMAGE"
docker image ls "$IMAGE" --format 'pushed {{.Repository}}:{{.Tag}} size={{.Size}}'
