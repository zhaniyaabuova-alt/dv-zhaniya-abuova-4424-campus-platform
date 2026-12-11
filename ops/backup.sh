#!/usr/bin/env bash
# MySQL backup -> S3 (s3://<prefix>-backups/mysql/). Scheduled by systemd timer at 02:36 UTC
# (backup_cron_utc = "36 2 * * *"). Old dumps expire after 30 days (S3 lifecycle rule).
set -euo pipefail
[[ $# -eq 0 ]] || { echo "usage: $0   (env: NAMESPACE, BACKUP_BUCKET)"; exit 2; }
source "$(dirname "$0")/env.sh"
need kubectl aws gzip

ts=$(date -u +%Y%m%dT%H%M%SZ)
file=$(mktemp "/tmp/campus-$ts-XXXX.sql.gz"); trap 'rm -f "$file"' EXIT
key="mysql/campus-$ts.sql.gz"

kubectl -n "$NAMESPACE" exec "$MYSQL_POD" -c mysql -- sh -c \
  'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysqldump -uroot --single-transaction --routines --triggers --set-gtid-purged=OFF --databases campus' \
  | gzip -9 > "$file"

size=$(stat -c %s "$file")
(( size > 200 )) || die "dump is too small ($size bytes), backup failed"
gzip -t "$file" || die "dump is not a valid gzip"
aws s3 cp "$file" "s3://$BACKUP_BUCKET/$key" --only-show-errors
echo "backup ok: s3://$BACKUP_BUCKET/$key ($size bytes)"
