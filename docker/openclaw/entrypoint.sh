#!/usr/bin/env bash
# Seed tenant state, inject runtime config, then exec the OpenClaw gateway.
set -euo pipefail

OPENCLAW_HOME="${OPENCLAW_HOME:-/home/openclaw/.openclaw}"
WORKSPACE_DIR="${WORKSPACE_DIR:-${OPENCLAW_HOME}/workspace}"
OBSIDIAN_VAULT="${OBSIDIAN_VAULT:-/data/obsidian}"
MCPORTER_HOME="${MCPORTER_HOME:-/home/openclaw/.mcporter}"
APP_USER="${APP_USER:-openclaw}"

fix_ownership() {
  if [[ "$(id -u)" -eq 0 ]]; then
    mkdir -p \
      "${OPENCLAW_HOME}" \
      "${WORKSPACE_DIR}/memory/templates" \
      "${WORKSPACE_DIR}/scripts" \
      "${WORKSPACE_DIR}/skills" \
      "${OPENCLAW_HOME}/plugin-skills" \
      "${OPENCLAW_HOME}/agents/main/qmd/xdg-config/qmd" \
      "${OPENCLAW_HOME}/agents/main/qmd/xdg-cache" \
      "${OPENCLAW_HOME}/extensions" \
      "${OPENCLAW_HOME}/credentials" \
      "${OBSIDIAN_VAULT}" \
      "${MCPORTER_HOME}"
    chown -R "${APP_USER}:${APP_USER}" \
      "${OPENCLAW_HOME}" \
      "${OBSIDIAN_VAULT}" \
      "${MCPORTER_HOME}" \
      /home/openclaw || true
  fi
}

run_as_app() {
  if [[ "$(id -u)" -eq 0 ]]; then
    exec gosu "${APP_USER}" "$@"
  fi
  exec "$@"
}

fix_ownership

if [[ "$(id -u)" -eq 0 ]]; then
  gosu "${APP_USER}" python3 /opt/openclaw/render-config.py
else
  python3 /opt/openclaw/render-config.py
fi

export HOME=/home/openclaw
export TMPDIR="${OPENCLAW_HOME}/tmp"
mkdir -p "${TMPDIR}"
if [[ "$(id -u)" -eq 0 ]]; then
  chown -R "${APP_USER}:${APP_USER}" "${TMPDIR}"
fi

PORT="${OPENCLAW_GATEWAY_PORT:-18789}"

if [[ "${1:-gateway}" == "gateway" ]]; then
  shift || true
  run_as_app openclaw gateway --port "${PORT}" "$@"
fi

run_as_app "$@"
