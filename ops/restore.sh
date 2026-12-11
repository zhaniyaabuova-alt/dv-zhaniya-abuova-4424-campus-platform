#!/usr/bin/env bash
# Restore MySQL from S3. Default: the latest dump.
#   ops/restore.sh            -> latest
#   ops/restore.sh mysql/campus-20261211T023600Z.sql.gz
set -euo pipefail
[[ $# -le 1 ]] || { echo "usage: $0 [s3-key|latest]"; exit 2; }
source "$(dirname "$0")/env.sh"
need kubectl aws gunzip
key="${1:-latest}"
if [[ "$key" == latest ]]; then
  key=$(aws s3api list-objects-v2 --bucket "$BACKUP_BUCKET" --prefix mysql/ --query 'sort_by(Contents,&LastModified)[-1].Key' --output text)
  [[ -n "$key" && "$key" != None ]] || die "no backups in s3://$BACKUP_BUCKET/mysql/"
fi
file=$(mktemp /tmp/restore-XXXX.sql.gz); trap 'rm -f "$file"' EXIT
aws s3 cp "s3://$BACKUP_BUCKET/$key" "$file" --only-show-errors
gzip -t "$file" || die "downloaded file is not a valid gzip"
echo "restoring s3://$BACKUP_BUCKET/$key ..."
gunzip -c "$file" | kubectl -n "$NAMESPACE" exec -i "$MYSQL_POD" -c mysql -- sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot'
kubectl -n "$NAMESPACE" exec "$MYSQL_POD" -c mysql -- sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot -N -e "SELECT COUNT(*) AS items FROM campus.items"' \
  | sed 's/^/items after restore: /'
echo "restore ok"
