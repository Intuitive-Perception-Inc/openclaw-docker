#!/usr/bin/env bash
# Seed tenant state, inject runtime config, install Discord if needed, then
# exec the OpenClaw gateway.
set -euo pipefail

APP_USER="${APP_USER:-openclaw}"
HOME_DIR="${HOME:-/home/openclaw}"
export HOME="${HOME_DIR}"

# OpenClaw 2026.9 uses OPENCLAW_HOME as the account home ($HOME replacement).
# This project used to put the state directory in that variable. Honour an
# explicit OPENCLAW_STATE_DIR, and treat a legacy OPENCLAW_HOME that points
# at the state directory as OPENCLAW_STATE_DIR.
if [[ -z "${OPENCLAW_STATE_DIR:-}" ]]; then
  if [[ "${OPENCLAW_HOME:-}" == "${HOME_DIR}/.openclaw" ]]; then
    OPENCLAW_STATE_DIR="${OPENCLAW_HOME}"
  else
    OPENCLAW_STATE_DIR="${HOME_DIR}/.openclaw"
  fi
fi
export OPENCLAW_STATE_DIR
if [[ "${OPENCLAW_HOME:-}" == "${OPENCLAW_STATE_DIR}" ]]; then
  unset OPENCLAW_HOME
fi

WORKSPACE_DIR="${WORKSPACE_DIR:-${OPENCLAW_STATE_DIR}/workspace}"
OBSIDIAN_VAULT="${OBSIDIAN_VAULT:-/data/obsidian}"
export WORKSPACE_DIR OBSIDIAN_VAULT

fix_ownership() {
  if [[ "$(id -u)" -eq 0 ]]; then
    mkdir -p \
      "${OPENCLAW_STATE_DIR}" \
      "${WORKSPACE_DIR}/memory/templates" \
      "${WORKSPACE_DIR}/scripts" \
      "${WORKSPACE_DIR}/skills" \
      "${OPENCLAW_STATE_DIR}/plugin-skills" \
      "${OPENCLAW_STATE_DIR}/extensions" \
      "${OPENCLAW_STATE_DIR}/agents/main/agent" \
      "${OPENCLAW_STATE_DIR}/credentials" \
      "${OPENCLAW_STATE_DIR}/tmp" \
      "${OBSIDIAN_VAULT}"
    chown -R "${APP_USER}:${APP_USER}" \
      "${OPENCLAW_STATE_DIR}" \
      "${OBSIDIAN_VAULT}" \
      /home/openclaw || true
  fi
}

run_as_app() {
  if [[ "$(id -u)" -eq 0 ]]; then
    gosu "${APP_USER}" "$@"
  else
    "$@"
  fi
}

exec_as_app() {
  if [[ "$(id -u)" -eq 0 ]]; then
    exec gosu "${APP_USER}" "$@"
  fi
  exec "$@"
}

render_config() {
  run_as_app python3 /opt/openclaw/render-config.py
}

discord_version() {
  local pkg="${OPENCLAW_STATE_DIR}/extensions/discord/package.json"
  if [[ ! -f "${pkg}" ]]; then
    echo ""
    return
  fi
  python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("version",""))' "${pkg}" 2>/dev/null || echo ""
}

install_discord_plugin() {
  local enabled="${DISCORD_ENABLED:-true}"
  local wanted="${DISCORD_PLUGIN_VERSION:-2026.9.7}"
  case "${enabled}" in
     1|true|TRUE|yes|YES|on|ON) ;;
     *) return 0 ;;
  esac

  local current
  current="$(discord_version)"
  if [[ "${current}" == "${wanted}" ]]; then
    echo "discord plugin ${wanted} already installed"
    return 0
  fi

  echo "Installing @openclaw/discord@${wanted} (found: ${current:-none})"
  local tarball=""
  tarball="$(ls /opt/openclaw/vendor/openclaw-discord-"${wanted}".tgz 2>/dev/null | head -n 1 || true)"

  # Official catalog install records a trusted plugin. Fall back to the
  # tarball packed into the image when the registry is unreachable.
  if run_as_app timeout 180 openclaw plugins install "@openclaw/discord@${wanted}" --pin --no-enable; then
    echo "installed discord from the official catalog"
  elif [[ -n "${tarball}" ]] && run_as_app timeout 180 openclaw plugins install "npm-pack:${tarball}" --force --pin --no-enable; then
    echo "installed discord from image tarball ${tarball}"
  else
    echo "WARNING: Discord plugin install failed. Gateway will start, but Discord stays offline until install succeeds." >&2
  fi
}

fix_ownership
render_config
install_discord_plugin
render_config

export TMPDIR="${OPENCLAW_STATE_DIR}/tmp"
mkdir -p "${TMPDIR}"
if [[ "$(id -u)" -eq 0 ]]; then
  chown -R "${APP_USER}:${APP_USER}" "${TMPDIR}"
fi

PORT="${OPENCLAW_GATEWAY_PORT:-18789}"

if [[ "${1:-gateway}" == "gateway" ]]; then
  shift || true
  exec_as_app openclaw gateway --port "${PORT}" "$@"
fi

exec_as_app "$@"
