#!/usr/bin/env bash
set -euo pipefail

# Backward-compatible entrypoint for environments that invoke plugin.sh.
# Canonical implementation: workstack-plugin.sh in this directory.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec "$SCRIPT_DIR/workstack-plugin.sh" "$@"