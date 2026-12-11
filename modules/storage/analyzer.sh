#!/usr/bin/env bash
set -u
BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
. "$BASE/modules/_lib.sh"

MODE="fast"
FILTER=""
for arg in "$@"; do
  case "$arg" in
    --full) MODE="full" ;;
    --fast) MODE="fast" ;;
    --help|-h)
      printf 'Usage: analyzer.sh [--fast|--full]\n'
      printf '  --fast   Quick summary (default)\n'
      printf '  --full   Include full Android package list\n'
      exit 0
      ;;
  esac
done

have() { command -v "$1" >/dev/null 2>&1; }

PM_BIN=""
if have pm; then PM_BIN=$(command -v pm)
elif [ -x /data/data/com.termux/files/usr/bin/pm ]; then PM_BIN=/data/data/com.termux/files/usr/bin/pm
fi

run_timeout() {
  local secs=$1; shift
  if have timeout; then
    timeout "$secs" "$@"
  else
    "$@"
  fi
}

ui_section "storage analyzer"
ui_info "Read-only scan. No files deleted, no processes killed."
printf '\n'

# --- Disk overview ---
ui_section "disk overview"
printf '  %s│%s %s%-20s %-8s %-8s %-8s %-5s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "mount" "size" "used" "avail" "use%" "$C_RESET"
seen=""
while read -r src size used avail pct mnt; do
  [ -n "${mnt:-}" ] || continue
  case " $seen " in *" $mnt "*) continue ;; esac
  seen="$seen $mnt"
  printf '  %s│%s %-20s %-8s %-8s %-8s %s%-5s%s\n' "$C_GRAY2" "$C_RESET" "$(ui_fit "$mnt" 20)" "$size" "$used" "$avail" "$(color_for_pct "${pct%\%}")" "$pct" "$C_RESET"
done < <(df -h / /data /data/data "$HOME" /var/cache 2>/dev/null | awk 'NR>1 {print $1,$2,$3,$4,$5,$6}')

printf '\n'

# --- Proot / dpkg packages ---
ui_section "proot packages (dpkg)"
if have dpkg-query; then
  pkg_count=$(dpkg-query -W -f='${binary:Package}\n' 2>/dev/null | wc -l | tr -d ' ')
  ui_kv_local() {
    printf '  %s│%s %s%-16s%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "$1" "$C_RESET" "$C_WHITE" "$2" "$C_RESET"
  }
  ui_kv_local "packages" "${pkg_count:-0}"
  printf '\n'
  printf '  %s│%s %s%-10s %s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "size(KB)" "package" "$C_RESET"
  dpkg-query -W -f='${Installed-Size}\t${binary:Package}\n' 2>/dev/null | sort -nr | head -n 10 | while IFS=$'\t' read -r sz name; do
    printf '  %s│%s %s%-10s%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$sz" "$C_RESET" "$C_WHITE" "$(ui_fit "$name" 40)" "$C_RESET"
  done
else
  ui_warn "dpkg-query not available."
fi

printf '\n'

# --- Android packages (pm) ---
ui_section "android packages (pm)"
if [ -n "$PM_BIN" ]; then
  mapfile -t ANDROID_PKGS < <(run_timeout 15 "$PM_BIN" list packages 2>/dev/null | sed 's/^package://')
  total=${#ANDROID_PKGS[@]}
  printf '  %s│%s %s%-16s%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "packages" "$C_RESET" "$C_WHITE" "$total" "$C_RESET"
  printf '  %s│%s %s%-16s%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "source" "$C_RESET" "$C_GRAY2" "$PM_BIN" "$C_RESET"

  if [ "$MODE" = "full" ]; then
    printf '\n'
    printf '  %s│%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "all packages:" "$C_RESET"
    i=1
    for p in "${ANDROID_PKGS[@]}"; do
      [ -n "$p" ] || continue
      printf '  %s│%s %s%4d%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$i" "$C_RESET" "$C_WHITE" "$p" "$C_RESET"
      i=$((i+1))
    done
  else
    printf '\n'
    printf '  %s│%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "sample (first 12):" "$C_RESET"
    i=0
    for p in "${ANDROID_PKGS[@]}"; do
      [ -n "$p" ] || continue
      i=$((i+1))
      printf '  %s│%s %s%4d%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$i" "$C_RESET" "$C_WHITE" "$p" "$C_RESET"
      [ "$i" -ge 12 ] && break
    done
    [ "$total" -gt 12 ] && ui_info "Use --full to list all Android packages."
  fi
else
  ui_warn "pm not found (cannot list Android packages)."
  ui_info "Tip: run inside Termux/proot with pm available."
fi

printf '\n'

# --- Data footprint (best-effort) ---
ui_section "data footprint (best-effort)"
printf '  %s│%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "paths scanned where accessible; permission denied shown honestly." "$C_RESET"

scan_path() {
  local label=$1 path=$2
  if [ ! -e "$path" ]; then
    printf '  %s│%s %s✗%s %-22s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$C_RESET" "$label" "$C_GRAY2" "missing" "$C_RESET"
    return
  fi
  if [ ! -r "$path" ] && [ ! -x "$path" ]; then
    printf '  %s│%s %s!%s %-22s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_AMBER" "$C_RESET" "$label" "$C_GRAY2" "permission denied" "$C_RESET"
    return
  fi
  local size
  size=$(run_timeout 3 du -sh "$path" 2>/dev/null | awk '{print $1}')
  if [ -n "$size" ]; then
    printf '  %s│%s %s✓%s %-22s %s%s%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GREEN" "$C_RESET" "$label" "$C_WHITE" "$size" "$C_RESET" "$C_GRAY2" "$(ui_fit "$path" 28)" "$C_RESET"
  else
    printf '  %s│%s %s!%s %-22s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_AMBER" "$C_RESET" "$label" "$C_GRAY2" "timeout/denied" "$C_RESET"
  fi
}

scan_path "termux home" "$HOME"
scan_path "termux data" "/data/data/com.termux"
scan_path "data/data" "/data/data"
scan_path "data/app" "/data/app"
scan_path "cache" "/var/cache"
scan_path "tmp" "/tmp"

# show accessible package dirs under /data/data (real visibility)
printf '\n'
if [ -d /data/data ] && [ -r /data/data ]; then
  visible=$(ls -1 /data/data 2>/dev/null | wc -l | tr -d ' ')
  printf '  %s│%s %s%-16s%s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY" "data/data dirs" "$C_RESET" "$C_WHITE" "${visible:-0}" "$C_RESET"
  if [ "${visible:-0}" -gt 0 ] && [ "${visible:-0}" -le 40 ]; then
    ls -1 /data/data 2>/dev/null | while read -r d; do
      printf '  %s│%s   %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$d" "$C_RESET"
    done
  elif [ "${visible:-0}" -gt 40 ]; then
    ls -1 /data/data 2>/dev/null | head -n 20 | while read -r d; do
      printf '  %s│%s   %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$d" "$C_RESET"
    done
    ui_info "... and $((visible - 20)) more"
  fi
else
  ui_warn "Cannot read /data/data directory listing."
fi

printf '\n'
ui_ok "Scan complete (read-only)."
