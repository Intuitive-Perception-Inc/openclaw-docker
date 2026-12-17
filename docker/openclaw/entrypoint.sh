#!/usr/bin/env bash
# Seed tenant state, inject runtime config, install Discord if needed, then
# exec the OpenClaw gateway.
set -euo pipefail

APP_USER="${APP_USER:-openclaw}"
HOME_DIR="${HOME:-/home/openclaw}"
export HOME="${HOME_DIR}"

# OpenClaw 2026.9 and later use OPENCLAW_HOME as the account home.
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

plugin_version() {
  python3 - "$OPENCLAW_STATE_DIR/extensions" "$1" << 'PY'
import json, os, sys
root, name = sys.argv[1], sys.argv[2]
if not os.path.isdir(root):
    raise SystemExit
for dirpath, _dirs, files in os.walk(root):
    if "package.json" not in files:
        continue
    try:
        data = json.load(open(os.path.join(dirpath, "package.json"), encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        continue
    if data.get("name") == name:
        print(data.get("version", ""))
        raise SystemExit
PY
}

install_pinned_plugin() {
  local enabled="$1"
  local label="$2"
  local spec="$3"
  local wanted="$4"
  local tarball_name="$5"
  case "${enabled}" in
     1|true|TRUE|yes|YES|on|ON) ;;
     *) return 0 ;;
  esac

  local current
  current="$(plugin_version "${spec}")"
  if [[ "${current}" == "${wanted}" ]]; then
    echo "${label} plugin ${wanted} already installed"
    return 0
  fi

  echo "Installing ${spec}@${wanted} (found: ${current:-none})"
  local tarball=""
  tarball="$(ls /opt/openclaw/vendor/${tarball_name} 2>/dev/null | head -n 1 || true)"

  # Official catalog install records a trusted plugin. Fall back to the
  # tarball packed into the image when the registry is unreachable.
  if run_as_app timeout 180 openclaw plugins install "${spec}@${wanted}" --pin --no-enable; then
    echo "installed ${label} from the official catalog"
  elif [[ -n "${tarball}" ]] && run_as_app timeout 180 openclaw plugins install "npm-pack:${tarball}" --force --pin --no-enable; then
    echo "installed ${label} from image tarball ${tarball}"
  else
    echo "WARNING: ${label} plugin install failed. Gateway will start without it." >&2
  fi
}

install_channel_plugins() {
  install_pinned_plugin \
    "${DISCORD_ENABLED:-true}" \
    "discord" \
    "@openclaw/discord" \
    "${DISCORD_PLUGIN_VERSION:-2026.12.10}" \
    "openclaw-discord-${DISCORD_PLUGIN_VERSION:-2026.12.10}.tgz"
  install_pinned_plugin \
    "${DUCKDUCKGO_ENABLED:-true}" \
    "duckduckgo" \
    "@openclaw/duckduckgo-plugin" \
    "${DUCKDUCKGO_PLUGIN_VERSION:-2026.12.10}" \
    "openclaw-duckduckgo-plugin-${DUCKDUCKGO_PLUGIN_VERSION:-2026.12.10}.tgz"
}

fix_ownership
render_config
install_channel_plugins
render_config

export TMPDIR="${OPENCLAW_STATE_DIR}/tmp"
mkdir -p "${TMPDIR}"
if [[ "$(id -u)" -eq 0 ]]; then
  chown -R "${APP_USER}:${APP_USER}" "${TMPDIR}"
fi

PORT="${OPENCLAW_GATEWAY_PORT:-18789}"

ensure_heartbeat_job() {
  case "${HEARTBEAT_ENABLED:-true}" in
     1|true|TRUE|yes|YES|on|ON) ;;
     *) return 0 ;;
  esac

  local attempt
  for attempt in $(seq 1 45); do
    if curl -fsS "http://127.0.0.1:${PORT}/healthz" >/dev/null 2>&1; then
      break
    fi
    if [[ "${attempt}" -eq 45 ]]; then
      echo "WARNING: gateway did not become healthy; heartbeat job was not created." >&2
      return 0
    fi
    sleep 2
  done

  local token_args=()
  if [[ -n "${OPENCLAW_GATEWAY_TOKEN:-}" ]]; then
    token_args=(--token "${OPENCLAW_GATEWAY_TOKEN}" --url "ws://127.0.0.1:${PORT}")
  fi

  local existing
  existing="$(run_as_app openclaw automations list --all --json "${token_args[@]}" 2>/dev/null || true)"
  if python3 -c 'import json,sys
raw=sys.argv[1]
try:
    data=json.loads(raw) if raw.strip() else {}
except Exception:
    sys.exit(1)
jobs=data.get("jobs", data if isinstance(data, list) else [])
for job in jobs:
    name=(job.get("name") or "")
    label=(job.get("displayName") or "")
    key=(job.get("declarationKey") or "")
    if name=="heartbeat-main" or key=="openclaw-docker:heartbeat-main" or label.startswith("Heartbeat"):
        sys.exit(0)
sys.exit(2)' "${existing}"; then
    echo "heartbeat automation already present"
    return 0
  fi

  echo "Creating the 30-minute heartbeat automation"
  if ! run_as_app openclaw automations add \
    --name heartbeat-main \
    --display-name "Heartbeat (main)" \
    --declaration-key openclaw-docker:heartbeat-main \
    --agent main \
    --every 30m \
    --session isolated \
    --light-context \
    --idle-only \
    --skip-if-scratch-empty \
    --announce \
    --delivery-target owner \
    --message "Review your automation scratch checklist and relevant session context. Do not infer or repeat old tasks from prior conversations. Take useful action only when needed. Use NO_REPLY when there is nothing to tell the user." \
    "${token_args[@]}"; then
    echo "WARNING: could not create the heartbeat automation." >&2
    return 0
  fi

  local job_id
  job_id="$(run_as_app openclaw automations list --all --json "${token_args[@]}" 2>/dev/null | python3 -c 'import json,sys
data=json.load(sys.stdin)
jobs=data.get("jobs", data if isinstance(data, list) else [])
for job in jobs:
    if job.get("name")=="heartbeat-main" or job.get("declarationKey")=="openclaw-docker:heartbeat-main":
        print(job.get("id",""))
        break')"
  local scratch="${OBSIDIAN_VAULT}/Operations/heartbeat-scratch.md"
  if [[ -n "${job_id}" && -f "${scratch}" ]]; then
    run_as_app openclaw automations scratch "${job_id}" --file "${scratch}" "${token_args[@]}" \
      || echo "WARNING: heartbeat job exists, but scratch was not loaded." >&2
  fi
}

if [[ "${1:-gateway}" == "gateway" ]]; then
  shift || true
  if [[ "$(id -u)" -eq 0 ]]; then
    gosu "${APP_USER}" openclaw gateway --port "${PORT}" "$@" &
  else
    openclaw gateway --port "${PORT}" "$@" &
  fi
  gateway_pid=$!
  ensure_heartbeat_job &
  helper_pid=$!
  term() {
    kill -TERM "${gateway_pid}" 2>/dev/null || true
  }
  trap term TERM INT
  wait "${gateway_pid}"
  status=$?
  kill "${helper_pid}" 2>/dev/null || true
  exit "${status}"
fi

exec_as_app "$@"
