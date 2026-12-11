#!/usr/bin/env bash
# os-omo control center
# Usage: os-omo [-h|--help] [-d|--deep] [--version]

set -u

BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
MOD="$BASE/modules"
VERSION_FILE="$BASE/VERSION"

. "$MOD/_lib.sh"
. "$MOD/_common.sh"
. "$MOD/_ui.sh"

usage() {
  cat <<'USAGE'
os-omo - terminal control center

Usage:
  os-omo            Launch interactive control center
  os-omo -h         Show this help
  os-omo -d         Show deep system report (non-interactive)
  os-omo --version  Show version

Commands:
  status            Alias for os-omo

Controls:
  Up/Down or j/k    Move selection
  Enter             Run selected module
  1-9               Jump to item
  q                 Quit
USAGE
}

version() {
  if [ -f "$VERSION_FILE" ]; then
    tr -d '[:space:]' < "$VERSION_FILE"
    printf '\n'
  else
    printf '0.0.0\n'
  fi
}

collect() {
  local load_all l1
  cores=$(nproc 2>/dev/null || echo 1)
  load_all=$(uptime 2>/dev/null | sed -E 's/.*load average[s]*: *//' || echo '0.00')
  l1=$(printf '%s' "$load_all" | awk -F'[, ]+' '{print $1}')
  [[ $l1 =~ ^[0-9]+([.][0-9]+)?$ ]] || l1=0
  load_short=$(awk -v l="$l1" 'BEGIN{printf "%.2f", l+0}')
  load_pct=$(pct_of "$(awk -v l="$l1" 'BEGIN{printf "%d", (l*100)}')" "$((cores * 100))")
  (( load_pct > 100 )) && load_pct=100

  read -r m_total m_used <<<"$(free -m 2>/dev/null | awk '/^Mem:/{print $2, $3}')"
  read -r s_total s_used <<<"$(free -m 2>/dev/null | awk '/^Swap:/{print $2, $3}')"
  m_total=${m_total:-0}; m_used=${m_used:-0}
  s_total=${s_total:-0}; s_used=${s_used:-0}
  [[ $m_total =~ ^[0-9]+$ ]] || m_total=0
  [[ $m_used =~ ^[0-9]+$ ]] || m_used=0
  [[ $s_total =~ ^[0-9]+$ ]] || s_total=0
  [[ $s_used =~ ^[0-9]+$ ]] || s_used=0
  mem_pct=$(pct_of "$m_used" "$m_total")
  swap_pct=$(pct_of "$s_used" "$s_total")

  read -r d_total d_used d_pct_raw <<<"$(df -Pk / 2>/dev/null | awk 'NR==2{gsub("%","",$5); print $2, $3, $5}')"
  d_total=${d_total:-0}; d_used=${d_used:-0}; d_pct=${d_pct_raw:-0}
  [[ $d_total =~ ^[0-9]+$ ]] || d_total=0
  [[ $d_used =~ ^[0-9]+$ ]] || d_used=0
  [[ $d_pct =~ ^[0-9]+$ ]] || d_pct=0

  os_name=$(. /etc/os-release 2>/dev/null && printf '%s' "${PRETTY_NAME:-Linux}" || uname -s)
  os_name=$(printf '%s' "$os_name" | tr -d '"')
  if [ -n "${PREFIX:-}" ] && printf '%s' "${PREFIX:-}" | grep -q "com.termux"; then
    env_name="termux"
  elif [ -f /proc/1/environ ] && tr '\0' '\n' < /proc/1/environ 2>/dev/null | grep -q 'container=proot'; then
    env_name="proot"
  elif [ -n "${container:-}" ]; then
    env_name="$container"
  else
    env_name="linux"
  fi
  arch=$(uname -m 2>/dev/null || echo unknown)
  timestamp=$(date '+%H:%M:%S' 2>/dev/null || echo "")
}

run_module() {
  local idx=$1 script target
  script=${menu_scripts[$idx]:-}
  [ -n "$script" ] || return 1
  target="$MOD/$script"
  if [ ! -f "$target" ]; then
    printf '\033[2J\033[H'
    render_header
    printf '\n'
    ui_err "Module not found: $script"
    ui_info "Expected at: $target"
    ui_pause
    return 1
  fi
  printf '\033[2J\033[H'
  render_header
  printf '\n'
  ui_section "${menu_titles[$idx]}"
  ui_line "Running ${script}"
  printf '\n'
  bash "$target"
  local rc=$?
  printf '\n'
  if [ $rc -eq 0 ]; then
    ui_ok "Done"
  else
    ui_err "Exited with code $rc"
  fi
  ui_pause
  return $rc
}

render_report() {
  collect
  render_header
  render_system
  printf '\n'
  ui_section "modules"
  local i
  for ((i = 0; i < ${#menu_titles[@]}; i++)); do
    if [ -f "$MOD/${menu_scripts[$i]}" ]; then
      printf '  %s│%s %s✓%s %-10s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_GREEN" "$C_RESET" "${menu_titles[$i]}" "$C_GRAY2" "${menu_scripts[$i]}" "$C_RESET"
    else
      printf '  %s│%s %s✗%s %-10s %s%s%s\n' "$C_GRAY2" "$C_RESET" "$C_RED" "$C_RESET" "${menu_titles[$i]}" "$C_GRAY2" "${menu_scripts[$i]} (missing)" "$C_RESET"
    fi
  done
  printf '\n'
}

interactive_menu() {
  local sel=0 key count
  count=${#menu_titles[@]}
  if [ ! -t 0 ] || [ ! -t 1 ]; then
    collect
    render_header
    render_system
    render_menu "$sel"
    render_help
    return 0
  fi

  trap 'ui_cursor_show; printf "\033[?25h\n"' EXIT INT TERM
  ui_cursor_hide
  printf '\033[2J\033[H'
  while true; do
    collect
    printf '\033[H'
    render_header
    render_system
    render_menu "$sel"
    render_help
    printf '\033[J'
    key=$(ui_read_key)
    case "$key" in
      up)
        sel=$(( (sel - 1 + count) % count ))
        # drain pending repeats to avoid flicker
        while IFS= read -rsn1 -t 0.01 _dk; do
          if [[ "$_dk" == $'\x1b' ]]; then
            IFS= read -rsn1 -t 0.01 _dk2 || break
            if [[ "$_dk2" == '[' || "$_dk2" == 'O' ]]; then
              IFS= read -rsn1 -t 0.01 _dk3 || break
              case "$_dk3" in
                A) sel=$(( (sel - 1 + count) % count )) ;;
                B) sel=$(( (sel + 1) % count )) ;;
                [0-9]) while IFS= read -rsn1 -t 0.005 _dk4; do [[ "$_dk4" =~ [A-Za-z~] ]] && break; done ;;
              esac
            fi
          else
            break
          fi
        done
        ;;
      down)
        sel=$(( (sel + 1) % count ))
        while IFS= read -rsn1 -t 0.01 _dk; do
          if [[ "$_dk" == $'\x1b' ]]; then
            IFS= read -rsn1 -t 0.01 _dk2 || break
            if [[ "$_dk2" == '[' || "$_dk2" == 'O' ]]; then
              IFS= read -rsn1 -t 0.01 _dk3 || break
              case "$_dk3" in
                A) sel=$(( (sel - 1 + count) % count )) ;;
                B) sel=$(( (sel + 1) % count )) ;;
                [0-9]) while IFS= read -rsn1 -t 0.005 _dk4; do [[ "$_dk4" =~ [A-Za-z~] ]] && break; done ;;
              esac
            fi
          else
            break
          fi
        done
        ;;
      enter)
        ui_cursor_show
        run_module "$sel"
        ui_cursor_hide
        printf '\033[2J\033[H'
        collect
        ;;
      quit)
        ui_cursor_show
        printf '\033[2J\033[H'
        return 0
        ;;
      [1-9])
        if (( key >= 1 && key <= count )); then
          sel=$((key - 1))
          ui_cursor_show
          run_module "$sel"
          ui_cursor_hide
          printf '\033[2J\033[H'
          collect
        fi
        ;;
      *) ;;
    esac
  done
}

main() {
  case "${1:-}" in
    -h|--help) usage; exit 0 ;;
    -d|--deep|--report) render_report; exit 0 ;;
    --version|-V) version; exit 0 ;;
    '') interactive_menu; exit 0 ;;
    *)
      ui_err "Unknown option: $1"
      printf '\n'
      usage
      exit 2
      ;;
  esac
}

main "$@"
