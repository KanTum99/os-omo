#!/usr/bin/env bash
set -euo pipefail
# Update by re-running installer from the installed source (or GitHub).
INSTALL_DIR="${OS_OMO_HOME:-$HOME/.local/share/os-omo}"
if [ -x "$INSTALL_DIR/install.sh" ]; then
  exec bash "$INSTALL_DIR/install.sh"
fi
echo "[os-omo] No existing install found at $INSTALL_DIR" >&2
echo "[os-omo] Run install.sh from a cloned repo or via curl." >&2
exit 1
