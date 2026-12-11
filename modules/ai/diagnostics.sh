#!/usr/bin/env bash
set -u
BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
. "$BASE/modules/_lib.sh"

ui_section "ai diagnostics"
ui_info "Local tool presence (no network calls)."
printf '\n'

check() {
  local name=$1 cmd=$2
  if command -v "$cmd" >/dev/null 2>&1; then
    local ver
    ver=$("$cmd" --version 2>/dev/null | head -n 1 || echo "installed")
    printf '  %s│%s %s✓%s %-10s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GREEN" "$C_RESET" "$name" "$C_GRAY2" "$(ui_fit "$ver" 40)" "$C_RESET"
  else
    printf '  %s│%s %s-%s %-10s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$C_RESET" "$name" "$C_GRAY2" "not found" "$C_RESET"
  fi
}

check "opencode" "opencode"
check "omo" "omo"
check "python" "python3"
check "node" "node"
check "git" "git"
check "curl" "curl"
