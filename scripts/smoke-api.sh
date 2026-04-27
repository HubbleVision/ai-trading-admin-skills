#!/usr/bin/env bash
# 可选冒烟：需 RESEARCH_LEDGER_BASE_URL 与 HUBBLE_ADMIN_KEY（勿写入 CI 日志）。
# 用法：RESEARCH_LEDGER_BASE_URL=... HUBBLE_ADMIN_KEY=... ./scripts/smoke-api.sh
set -euo pipefail

: "${RESEARCH_LEDGER_BASE_URL:?set RESEARCH_LEDGER_BASE_URL}"
: "${HUBBLE_ADMIN_KEY:?set HUBBLE_ADMIN_KEY}"

BASE="${RESEARCH_LEDGER_BASE_URL%/}"
code="$(curl -sS -o /tmp/rl-smoke-body.json -w '%{http_code}' -G "$BASE/api/ops/verification/tasks" \
  -H "X-Hubble-Admin-Key: $HUBBLE_ADMIN_KEY" \
  --data-urlencode "pageSize=1")"

if [[ "$code" != "200" ]]; then
  echo "smoke-api: HTTP $code" >&2
  cat /tmp/rl-smoke-body.json >&2
  exit 1
fi

grep -q '"tasks"' /tmp/rl-smoke-body.json || {
  echo "smoke-api: response missing tasks array" >&2
  cat /tmp/rl-smoke-body.json >&2
  exit 1
}

echo "smoke-api: OK (HTTP 200, JSON has tasks)"
