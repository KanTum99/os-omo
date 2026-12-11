#!/usr/bin/env bash
set -u
BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
. "$BASE/modules/_lib.sh"

ui_section "port check"
ui_info "Listening ports (read-only)."
printf '\n'

if command -v ss >/dev/null 2>&1; then
  printf '  %s│%s %s%-6s %-22s %s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "PROTO" "ADDRESS" "PROCESS" "$C_RESET"
  ss -tulnp 2>/dev/null | awk 'NR>1 {print $1, $5, $7}' | head -n 20 | while read -r proto addr proc; do
    proc=$(printf '%s' "$proc" | sed -n 's/.*users:(("\([^"]*\)".*/\1/p')
    [ -n "$proc" ] || proc="-"
    printf '  %s│%s %s%-6s%s %-22s %s%s%s\n' \
      "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$proto" "$C_RESET" "$(ui_fit "$addr" 22)" "$C_WHITE" "$(ui_fit "$proc" 18)" "$C_RESET"
  done
else
  ui_warn "ss not found. Install iproute2 to use this module."
fi
