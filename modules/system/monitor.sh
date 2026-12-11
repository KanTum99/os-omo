#!/usr/bin/env bash
set -u
BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
. "$BASE/modules/_lib.sh"

ui_section "monitor"
cores=$(nproc 2>/dev/null || echo 1)
load=$(uptime 2>/dev/null | sed -E 's/.*load average[s]*: *//' || echo "N/A")
read -r m_total m_used m_avail <<<"$(free -m 2>/dev/null | awk '/^Mem:/{print $2,$3,$7}')"
read -r d_size d_used d_avail d_pct <<<"$(df -h / 2>/dev/null | awk 'NR==2{print $2,$3,$4,$5}')"

ui_kv_line() {
  printf '  %s│%s %s%-10s%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "$1" "$C_RESET" "$C_WHITE" "${2:-N/A}" "$C_RESET"
}

ui_kv_line "host" "$(hostname 2>/dev/null || echo unknown)"
ui_kv_line "os" "$(. /etc/os-release 2>/dev/null && printf '%s' "${PRETTY_NAME:-Linux}" || uname -s)"
ui_kv_line "kernel" "$(uname -sr 2>/dev/null || echo N/A)"
ui_kv_line "arch" "$(uname -m 2>/dev/null || echo N/A)"
ui_kv_line "uptime" "$(uptime -p 2>/dev/null || uptime 2>/dev/null | sed 's/.*up *//;s/, *[0-9]* user.*//' || echo N/A)"
ui_kv_line "load" "${load} (${cores}c)"
ui_kv_line "memory" "${m_used:-?}M / ${m_total:-?}M (avail ${m_avail:-?}M)"
ui_kv_line "disk /" "${d_used:-?} / ${d_size:-?} (${d_pct:-?} used, ${d_avail:-?} free)"
