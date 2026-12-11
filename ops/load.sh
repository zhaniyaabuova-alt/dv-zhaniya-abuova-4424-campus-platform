#!/usr/bin/env bash
# Load generator for the HPA / rolling-update demo. Uses hey if installed, otherwise a curl loop.
#   ops/load.sh http://<ip>/ 180     (URL, seconds)
set -euo pipefail
[[ $# -ge 1 && $# -le 3 ]] || { echo "usage: $0 <url> [seconds=120] [concurrency=50]"; exit 2; }
URL="$1"; SECS="${2:-120}"; C="${3:-50}"
if command -v hey >/dev/null; then
  hey -z "${SECS}s" -c "$C" "$URL"
else
  end=$((SECONDS + SECS)); ok=0; bad=0
  while (( SECONDS < end )); do
    for _ in $(seq "$C"); do curl -s -o /dev/null -w '%{http_code}\n' --max-time 5 "$URL" & done | \
      while read -r code; do [[ "$code" == 2* ]] && echo ok || echo bad; done > /tmp/load.$$ ; wait
    ok=$((ok + $(grep -c ok /tmp/load.$$ || true))); bad=$((bad + $(grep -c bad /tmp/load.$$ || true)))
  done
  rm -f /tmp/load.$$; echo "requests ok=$ok failed=$bad"; (( bad == 0 ))
fi
