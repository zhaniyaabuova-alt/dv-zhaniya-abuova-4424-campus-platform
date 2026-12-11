# 0004. Backups: mysqldump → S3 by a systemd timer at 02:36 UTC, 30-day lifecycle

Status: accepted · Date: 2026-12-11

## Context
Variant: `backup_cron_utc = 36 2 * * *`, `backup_retention_days = 30`. MySQL runs in the cluster.
Learner Lab stops the VM when the session ends.

## Decision
* `ops/backup.sh` runs `mysqldump --single-transaction` inside the MySQL pod, gzips it, checks it and uploads it
  to `s3://dv-zhaniya-abuova-4424-backups/mysql/campus-<UTC time>.sql.gz`.
* A **systemd timer** on the node runs it at `OnCalendar=*-*-* 02:36:00 UTC` (= cron `36 2 * * *` in UTC).
  `Persistent=true` runs a missed backup right after the next boot (the lab VM is often off at 02:36).
* S3 lifecycle rule deletes objects under `mysql/` after **30 days**; the bucket is versioned, encrypted and
  private.
* `ops/restore.sh` restores the latest (or a chosen) dump; tested: delete rows → restore → rows are back.

## Alternatives
* Kubernetes CronJob: also fine, but it would need an image with both mysqldump and the AWS CLI, and it does not
  catch up after the VM was off.
* EBS snapshots: whole-disk, not portable, harder to restore one database.

## Consequences
+ Backups are off the node, in the same region, and expire automatically.
− Logical dumps are fine for a small DB; a big DB would need binlog / point-in-time recovery.
