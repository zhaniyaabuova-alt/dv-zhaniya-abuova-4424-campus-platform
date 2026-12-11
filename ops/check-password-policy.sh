#!/usr/bin/env bash
# CI gate: calls POST /api/admin/check-password with weak and strong examples from my variant
# (min length 15, symbol required). Fails if a weak password passes or a strong one fails.
set -euo pipefail
[[ $# -eq 1 ]] || { echo "usage: $0 <base-url>   e.g. $0 http://127.0.0.1:8000"; exit 2; }
BASE="$1"
command -v jq >/dev/null || { echo "jq is required"; exit 2; }
fail=0
check() { # $1 = expected ok (true/false), $2 = password
  got=$(curl -fsS -X POST "$BASE/api/admin/check-password" -H 'content-type: application/json' \
        -d "$(jq -n --arg p "$2" '{password:$p}')" | jq -r .ok)
  if [[ "$got" == "$1" ]]; then echo "OK    expected ok=$1  (${#2} chars)"; else echo "FAIL  expected ok=$1 got ok=$got (${#2} chars)"; fail=1; fi
}
check false 'Short-Pass1!'            # 12 chars: below 15
check false 'Fourteen-Ch1!a'          # 14 chars: below 15
check false 'NoSymbolPassword2026'    # no special character
check false 'all-lower-case-2026!'    # no upper case
check false 'ALL-UPPER-CASE-2026!'    # no lower case
check false 'No-Digits-In-Here!!'     # no digit
check true  'Lang-Exchange-2026!'     # 19 chars, upper, lower, digit, symbol
check true  'Abuova_s23068299#Ok'     # 19 chars
exit $fail
