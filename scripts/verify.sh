#!/usr/bin/env bash
# Smoke-check a running compose stack.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "OK   $*"; }

command -v docker >/dev/null || fail "docker is not installed"

docker compose ps >/dev/null || fail "compose project is not running"

broker_code="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:18790/health || true)"
[[ "$broker_code" == "200" ]] || fail "broker-proxy /health returned ${broker_code:-no response}"
ok "broker-proxy /health"

gw_code="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:18789/healthz || true)"
[[ "$gw_code" == "200" ]] || fail "openclaw /healthz returned ${gw_code:-no response}"
ok "openclaw /healthz"

if [[ -f .env ]]; then
  # shellcheck disable=SC1091
  set -a
  # shellcheck disable=SC1091
  source .env
  set +a
fi

if [[ -n "${OPENCLAW_GATEWAY_TOKEN:-}" && "${OPENCLAW_GATEWAY_TOKEN}" != "change-me-gateway-token" ]]; then
  docker compose exec -T openclaw openclaw health --token "$OPENCLAW_GATEWAY_TOKEN" >/dev/null \
    && ok "openclaw health (authenticated)" \
    || echo "WARN authenticated health check failed (gateway may still be starting)"
fi

echo
echo "Stack looks healthy."
echo "Control UI: http://127.0.0.1:${PUBLISH_GATEWAY:-18789}/"
echo "Paste OPENCLAW_GATEWAY_TOKEN from .env into Settings."
