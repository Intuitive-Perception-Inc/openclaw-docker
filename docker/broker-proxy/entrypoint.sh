#!/usr/bin/env bash
set -euo pipefail

: "${IDENTITY_ACCESS_URL:?IDENTITY_ACCESS_URL is required}"
: "${TENANT_ID:?TENANT_ID is required}"
: "${AGENT_ID:?AGENT_ID is required}"
: "${AGENT_SECRET:?AGENT_SECRET is required}"
: "${BROKER_URL:?BROKER_URL is required}"

if [[ "${AGENT_ID}" == "change-me-agent-id" || "${AGENT_SECRET}" == "change-me-agent-secret" ]]; then
  echo "ERROR: AGENT_ID / AGENT_SECRET still have placeholder values. Edit .env." >&2
  exit 1
fi

exec python3 /app/proxy2.py
