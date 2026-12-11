# shellcheck shell=bash disable=SC2034
# Shared settings for ops scripts (sourced, not executed). Values from my variant.
PREFIX="${PREFIX:-dv-zhaniya-abuova-4424}"
NAMESPACE="${NAMESPACE:-$PREFIX}"
AWS_REGION="${AWS_REGION:-us-east-1}"
export AWS_DEFAULT_REGION="$AWS_REGION"
BACKUP_BUCKET="${BACKUP_BUCKET:-$PREFIX-backups}"
MYSQL_STS="${MYSQL_STS:-$PREFIX-mysql}"
MYSQL_POD="${MYSQL_POD:-$PREFIX-mysql-0}"
APP_DEPLOY="${APP_DEPLOY:-$PREFIX-app}"
ECR_REPO_NAME="${ECR_REPO_NAME:-$PREFIX/campus-app}"
SSM_PATH="/$PREFIX"
export KUBECONFIG="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"

die() { echo "ERROR: $*" >&2; exit 1; }
need() { for c in "$@"; do command -v "$c" >/dev/null 2>&1 || die "command not found: $c"; done; }
ecr_registry() { echo "$(aws sts get-caller-identity --query Account --output text).dkr.ecr.$AWS_REGION.amazonaws.com"; }
