#!/usr/bin/env bash
set -u
BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
MOD="$BASE/modules"
. "$MOD/_lib.sh"

items=("analyzer" "cleaner")
desc=("scan packages & disk (read-only)" "reclaim cache space (dry-run first)")
scripts=("storage/analyzer.sh" "storage/cleaner.sh")

run_item() {
  local idx=$1
  local target="$MOD/${scripts[$idx]}"
  printf '\033[2J\033[H'
  ui_title "OS-OMO" "$(date '+%H:%M:%S' 2>/dev/null || true)"
  ui_line "storage · ${items[$idx]}"
  printf '\n'
  if [ ! -f "$target" ]; then
    ui_err "Missing: ${scripts[$idx]}"
    ui_pause
    return 1
  fi
  bash "$target"
  local rc=$?
  printf '\n'
  [ $rc -eq 0 ] && ui_ok "Done" || ui_err "Exited with code $rc"
  ui_pause
  return $rc
}

render() {
  local sel=$1 i
  ui_title "OS-OMO" "$(date '+%H:%M:%S' 2>/dev/null || true)"
  ui_line "storage · reclaim / inspect"
  printf '\n'
  ui_section "storage"
  for ((i=0; i<${#items[@]}; i++)); do
    if (( i == sel )); then
      printf '  %s│%s %s›%s %s%d%s  %s%s%s\n' \
        "$C_GRAY2" "$C_RESET" "$C_BLUE" "$C_RESET" \
        "$C_BLUE2$C_BOLD" "$((i+1))" "$C_RESET" \
        "$C_BOLD$C_WHITE" "${items[$i]}" "$C_RESET"
    else
      printf '  %s│%s   %s%d%s  %s%s%s\n' \
        "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$((i+1))" "$C_RESET" \
        "$C_WHITE" "${items[$i]}" "$C_RESET"
    fi
  done
  printf '\n'
  ui_info "clean = reclaim space · kill heavy = reclaim RAM/CPU (separate action)"
  printf '\n'
  printf '  %s↑/↓ move · enter run · 1-2 jump · q back%s\n' "$C_GRAY2" "$C_RESET"
}

if [ ! -t 0 ] || [ ! -t 1 ]; then
  # non-interactive: show analyzer summary
  bash "$MOD/storage/analyzer.sh"
  exit $?
fi

sel=0
trap 'ui_cursor_show; printf "\033[?25h"' EXIT INT TERM
ui_cursor_hide
printf '\033[2J\033[H'
while true; do
  printf '\033[H'
  render "$sel"
  printf '\033[J'
  key=$(ui_read_key)
  case "$key" in
    up)   sel=$(( (sel - 1 + ${#items[@]}) % ${#items[@]} )) ;;
    down) sel=$(( (sel + 1) % ${#items[@]} )) ;;
    enter)
      ui_cursor_show
      run_item "$sel"
      ui_cursor_hide
      printf '\033[2J\033[H'
      ;;
    quit)
      ui_cursor_show
      printf '\033[2J\033[H'
      exit 0
      ;;
    1|2)
      sel=$((key-1))
      ui_cursor_show
      run_item "$sel"
      ui_cursor_hide
      printf '\033[2J\033[H'
      ;;
    *) ;;
  esac
done
