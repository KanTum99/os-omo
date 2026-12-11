#!/usr/bin/env bash
set -u
BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
. "$BASE/modules/_lib.sh"

ui_section "omo status"
ui_info "Read-only status. No network calls, no config changes."
printf '\n'

have() { command -v "$1" >/dev/null 2>&1; }
run_timeout() {
  local secs=$1; shift
  if have timeout; then timeout "$secs" "$@"; else "$@"; fi
}

OMO_BIN=$(command -v omo 2>/dev/null || true)
ui_section "binary"
if [ -n "$OMO_BIN" ]; then
  printf '  %s│%s %s✓%s %-10s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GREEN" "$C_RESET" "omo" "$C_GRAY2" "$(ui_fit "$OMO_BIN" 48)" "$C_RESET"
  ver=$(run_timeout 5 omo --version 2>/dev/null | head -n 1 || true)
  [ -n "$ver" ] && printf '  %s│%s %s%-10s%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "version" "$C_RESET" "$C_WHITE" "$(ui_fit "$ver" 52)" "$C_RESET"
  real=$(readlink -f "$OMO_BIN" 2>/dev/null || true)
  [ -n "$real" ] && printf '  %s│%s %s%-10s%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "resolved" "$C_RESET" "$C_GRAY2" "$(ui_fit "$real" 52)" "$C_RESET"
else
  printf '  %s│%s %s-%s %-10s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$C_RESET" "omo" "$C_GRAY2" "not found in PATH" "$C_RESET"
fi

printf '\n'
ui_section "paths"
check_path() {
  local label=$1 path=$2
  if [ -e "$path" ]; then
    local kind size
    kind="file"
    [ -d "$path" ] && kind="dir"
    size=$(du -sh "$path" 2>/dev/null | awk '{print $1}')
    [ -n "$size" ] || size="?"
    printf '  %s│%s %s✓%s %-14s %s%-6s%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GREEN" "$C_RESET" "$label" "$C_WHITE" "$size" "$C_RESET" "$C_GRAY2" "$(ui_fit "$path" 40)" "$C_RESET"
  else
    printf '  %s│%s %s-%s %-14s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$C_RESET" "$label" "$C_GRAY2" "missing: $path" "$C_RESET"
  fi
}

check_path "local bin" "$HOME/.local/bin/omo"
check_path "omo home" "$HOME/.omo"
check_path "runtime" "$HOME/.omo/binary-runtime"
check_path "config" "$HOME/.omo/omo.jsonc"
check_path "agent" "$HOME/.omo/agent"
check_path "memory" "$HOME/.omo/memory"

printf '\n'
ui_section "runtime versions"
if [ -d "$HOME/.omo/binary-runtime" ]; then
  found=0
  for d in "$HOME/.omo/binary-runtime"/*; do
    [ -d "$d" ] || continue
    found=1
    name=$(basename "$d")
    size=$(du -sh "$d" 2>/dev/null | awk '{print $1}')
    mark=" "
    [ -x "$d/omo" ] && mark="✓"
    printf '  %s│%s %s%s%s %-14s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GREEN" "$mark" "$C_RESET" "$name" "$C_GRAY2" "${size:-?}" "$C_RESET"
  done
  [ "$found" -eq 1 ] || printf '  %s│%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY2" "no runtime versions found" "$C_RESET"
else
  printf '  %s│%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY2" "no runtime directory" "$C_RESET"
fi

printf '\n'
ui_section "related tools"
for cmd in opencode bun node npm python3 git; do
  if have "$cmd"; then
    v=$("$cmd" --version 2>/dev/null | head -n 1 || echo installed)
    printf '  %s│%s %s✓%s %-10s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GREEN" "$C_RESET" "$cmd" "$C_GRAY2" "$(ui_fit "$v" 44)" "$C_RESET"
  else
    printf '  %s│%s %s-%s %-10s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$C_RESET" "$cmd" "$C_GRAY2" "not found" "$C_RESET"
  fi
done

printf '\n'
ui_ok "omo status complete (read-only)."
