#!/usr/bin/env bash
set -u
BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
. "$BASE/modules/_lib.sh"

MODE="list"
for arg in "$@"; do
  case "$arg" in
    --go|--clean) MODE="clean" ;;
    --list|-n|--dry-run) MODE="list" ;;
    -h|--help)
      printf 'Usage: cleaner.sh [--list|--go]\n'
      printf '  --list   Show cleanable cache files (default)\n'
      printf '  --go     Delete cleanable cache files\n'
      exit 0
      ;;
  esac
done

ui_section "storage cleaner"
if [ "$MODE" = "list" ]; then
  ui_info "Dry run. Pass --go to delete."
else
  ui_warn "Cleaning mode: deleting cache files."
fi
printf '\n'

declare -a TARGETS=()
add_target() {
  local label=$1 path=$2
  [ -d "$path" ] || return 0
  TARGETS+=("$label|$path")
}

add_target "apt archives" "/var/cache/apt/archives"
add_target "apt lists" "/var/lib/apt/lists"
add_target "npm cache" "$HOME/.npm/_cacache"
add_target "pnpm store" "$HOME/.local/share/pnpm/store"
add_target "bun cache" "$HOME/.bun/install/cache"
add_target "pip cache" "$HOME/.cache/pip"
add_target "uv cache" "$HOME/.cache/uv"
add_target "yarn cache" "$HOME/.cache/yarn"

found=0
total_files=0
total_bytes=0

for item in "${TARGETS[@]}"; do
  label=${item%%|*}
  path=${item#*|}
  # count files and bytes (safe, no eval)
  files=$(find "$path" -type f 2>/dev/null | wc -l | tr -d ' ')
  bytes=$(du -sb "$path" 2>/dev/null | awk '{print $1}')
  [[ $files =~ ^[0-9]+$ ]] || files=0
  [[ $bytes =~ ^[0-9]+$ ]] || bytes=0
  [ "$files" -eq 0 ] && continue

  found=1
  total_files=$((total_files + files))
  total_bytes=$((total_bytes + bytes))
  size=$(human_short "$bytes")
  printf '  %s│%s %s%-14s%s %s%6s files%s  %s%s%s\n' \
    "$C_GRAY2" "$C_RESET" "$C_WHITE" "$label" "$C_RESET" \
    "$C_GRAY2" "$files" "$C_RESET" "$C_GRAY" "$size" "$C_RESET"
  ui_step "$path"

  if [ "$MODE" = "clean" ]; then
    # remove files inside known cache dirs; keep directory structure
    find "$path" -mindepth 1 -type f -delete 2>/dev/null || true
    find "$path" -mindepth 1 -type d -empty -delete 2>/dev/null || true
  fi
done

printf '\n'
if [ "$found" -eq 0 ]; then
  ui_ok "No cache files found."
else
  printf '  %s│%s %s%-14s%s %s%6s files%s  %s%s%s\n' \
    "$C_GRAY2" "$C_RESET" "$C_BOLD$C_WHITE" "total" "$C_RESET" \
    "$C_GRAY2" "$total_files" "$C_RESET" "$C_GRAY" "$(human_short "$total_bytes")" "$C_RESET"
  if [ "$MODE" = "clean" ]; then
    ui_ok "Cache cleaned."
  else
    printf '\n'
    ui_info "Run with --go to clean."
  fi
fi
