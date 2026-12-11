#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR="${OS_OMO_HOME:-$HOME/.local/share/os-omo}"
BIN_DIR="${OS_OMO_BIN:-$HOME/.local/bin}"

rm -f "$BIN_DIR/os-omo" "$BIN_DIR/status"
rm -rf "$INSTALL_DIR"

printf '  [os-omo] ✓ Removed os-omo\n'
printf '  [os-omo] Note: PATH line in ~/.profile (if added) was left untouched.\n'
