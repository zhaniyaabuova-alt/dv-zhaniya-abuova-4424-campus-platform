#!/usr/bin/env bash
# Add a semver tag to an image that is already in ECR (same digest, no rebuild).
set -euo pipefail
[[ $# -eq 2 ]] || { echo "usage: $0 <existing-tag> <new-tag>   e.g. $0 1a2b3c4 v1.0.0"; exit 2; }
source "$(dirname "$0")/env.sh"
need aws
if aws ecr describe-images --repository-name "$ECR_REPO_NAME" --image-ids imageTag="$2" >/dev/null 2>&1; then
  echo "tag $2 already exists"; exit 0; fi
manifest=$(aws ecr batch-get-image --repository-name "$ECR_REPO_NAME" --image-ids imageTag="$1" --query 'images[0].imageManifest' --output text)
[[ -n "$manifest" && "$manifest" != None ]] || die "image tag $1 not found in ECR"
aws ecr put-image --repository-name "$ECR_REPO_NAME" --image-tag "$2" --image-manifest "$manifest" >/dev/null
echo "tagged $ECR_REPO_NAME:$1 as $2"
