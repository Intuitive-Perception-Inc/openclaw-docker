#!/usr/bin/env bash
# Create .env from .env.example and generate a gateway token if still a placeholder.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "Created .env from .env.example"
else
  echo ".env already exists (not overwritten)"
fi

if grep -q '^OPENCLAW_GATEWAY_TOKEN=change-me-gateway-token$' .env; then
  token="$(openssl rand -hex 24)"
  if [[ "$(uname -s)" == "Darwin" ]]; then
    sed -i '' "s/^OPENCLAW_GATEWAY_TOKEN=change-me-gateway-token$/OPENCLAW_GATEWAY_TOKEN=${token}/" .env
  else
    sed -i "s/^OPENCLAW_GATEWAY_TOKEN=change-me-gateway-token$/OPENCLAW_GATEWAY_TOKEN=${token}/" .env
  fi
  echo "Generated OPENCLAW_GATEWAY_TOKEN"
fi

echo
echo "Still required before first start:"
echo "  AGENT_ID / AGENT_SECRET     (IdentityAccess agent for the broker)"
echo "  DISCORD_BOT_TOKEN           (if Discord is enabled)"
echo "  DISCORD_ALLOW_FROM / DISCORD_GUILD_ID / DISCORD_OWNER"
echo "  WORKSTACK_AGENT_ID / SECRET (defaults to AGENT_ID / AGENT_SECRET if left empty)"
