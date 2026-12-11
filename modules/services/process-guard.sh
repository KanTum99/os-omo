#!/usr/bin/env bash
set -u
BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
. "$BASE/modules/_lib.sh"

ui_section "process guard"
ui_info "Top processes by CPU / memory (read-only)."
printf '\n'

printf '  %s│%s %s%-7s %-7s %-5s %s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "PID" "USER" "CPU%" "COMMAND" "$C_RESET"
ps -eo pid=,user=,pcpu=,pmem=,args= --sort=-pcpu 2>/dev/null | head -n 8 | while read -r pid user cpu mem cmd; do
  cmd=$(printf '%s' "$cmd" | awk '{print $1}' | sed 's|.*/||')
  printf '  %s│%s %s%-7s%s %-7s %s%-5s%s %s\n' \
    "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$pid" "$C_RESET" "$user" "$C_WHITE" "$cpu" "$C_RESET" "$(ui_fit "$cmd" 28)"
done

printf '\n'
printf '  %s│%s %s%-7s %-7s %-5s %s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "PID" "USER" "MEM%" "COMMAND" "$C_RESET"
ps -eo pid=,user=,pmem=,pcpu=,args= --sort=-pmem 2>/dev/null | head -n 8 | while read -r pid user mem cpu cmd; do
  cmd=$(printf '%s' "$cmd" | awk '{print $1}' | sed 's|.*/||')
  printf '  %s│%s %s%-7s%s %-7s %s%-5s%s %s\n' \
    "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$pid" "$C_RESET" "$user" "$C_WHITE" "$mem" "$C_RESET" "$(ui_fit "$cmd" 28)"
done
