#!/usr/bin/env bash
# Create host bind-mount directories for one tenant instance.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DATA="${OPENCLAW_DATA_DIR:-$ROOT/data}"

mkdir -p \
  "$DATA/openclaw/workspace/memory" \
  "$DATA/openclaw/agents/main/agent" \
  "$DATA/openclaw/extensions" \
  "$DATA/openclaw/plugin-skills" \
  "$DATA/openclaw/credentials" \
  "$DATA/openclaw/tmp" \
  "$DATA/obsidian"

# Official/OpenClaw images and this image both expect uid 1000.
if [[ "$(uname -s)" == "Linux" ]] && [[ "$(id -u)" -eq 0 ]]; then
  chown -R 1000:1000 "$DATA"
fi

echo "Prepared data directory at $DATA"
echo "  $DATA/openclaw  -> /home/openclaw/.openclaw"
echo "  $DATA/obsidian  -> /data/obsidian"
echo "Builtin memory index is created at agents/main/agent/openclaw-agent.sqlite on first search."
