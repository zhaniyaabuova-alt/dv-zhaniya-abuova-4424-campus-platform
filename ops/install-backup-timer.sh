#!/usr/bin/env bash
# Install the systemd timer that runs ops/backup.sh every day at 02:36 UTC (backup_cron_utc "36 2 * * *").
set -euo pipefail
[[ $# -eq 0 ]] || { echo "usage: sudo $0"; exit 2; }
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
DIR="$(cd "$(dirname "$0")" && pwd)"
install -m 0644 "$DIR/systemd/dv-zhaniya-abuova-4424-backup.service" /etc/systemd/system/
install -m 0644 "$DIR/systemd/dv-zhaniya-abuova-4424-backup.timer"   /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now dv-zhaniya-abuova-4424-backup.timer
systemctl list-timers dv-zhaniya-abuova-4424-backup.timer --no-pager
