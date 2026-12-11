#!/usr/bin/env bash
# _lib.sh - shared UI primitives for os-omo.
# Sourced by status.sh and modules. Safe with `set -u`.

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_RESET=$'\e[0m'; C_BOLD=$'\e[1m'; C_DIM=$'\e[2m'
  C_WHITE=$'\e[97m'; C_GRAY=$'\e[38;5;250m'; C_GRAY2=$'\e[38;5;244m'
  C_BLUE=$'\e[38;5;39m'; C_BLUE2=$'\e[38;5;75m'
  C_GREEN=$'\e[38;5;42m'; C_AMBER=$'\e[38;5;214m'; C_RED=$'\e[38;5;203m'
else
  C_RESET='' C_BOLD='' C_DIM=''
  C_WHITE='' C_GRAY='' C_GRAY2=''
  C_BLUE='' C_BLUE2=''
  C_GREEN='' C_AMBER='' C_RED=''
fi

ui_cols() {
  local c=${COLUMNS:-0}
  [[ $c =~ ^[0-9]+$ ]] || c=0
  if (( c == 0 )) && [ -t 1 ]; then
    c=$(stty size 2>/dev/null | awk '{print $2}' || echo 0)
  fi
  [[ $c =~ ^[0-9]+$ ]] || c=64
  (( c < 36 )) && c=36
  (( c > 80 )) && c=80
  printf '%s' "$c"
}

ui_clear() {
  if [ -t 1 ]; then
    printf '\033[2J\033[H'
  fi
}

ui_clear_end() {
  if [ -t 1 ]; then
    printf '\033[J'
  fi
}

ui_cursor_hide() { [ -t 1 ] && printf '\033[?25l' || true; }
ui_cursor_show() { [ -t 1 ] && printf '\033[?25h' || true; }

ui_title() {
  local name=$1 meta=${2:-}
  printf '  %s▲%s %s%s%s' "$C_BLUE" "$C_RESET" "$C_BOLD$C_WHITE" "$name" "$C_RESET"
  [ -n "$meta" ] && printf '  %s%s%s' "$C_GRAY2" "$meta" "$C_RESET"
  printf '\n'
}

ui_line() {
  printf '  %s│%s %s\n' "$C_GRAY2" "$C_RESET" "${1:-}"
}

ui_section() {
  printf '  %s◇%s %s%s%s\n' "$C_BLUE" "$C_RESET" "$C_GRAY2" "$1" "$C_RESET"
}

ui_rule() {
  local width=${1:-$(ui_cols)} i out=''
  (( width > 78 )) && width=78
  for ((i = 0; i < width - 4; i++)); do out+='─'; done
  printf '  %s%s%s\n' "$C_GRAY2" "$out" "$C_RESET"
}

ui_fit() {
  local s=$1 max=$2
  (( max < 1 )) && max=1
  if (( ${#s} > max )); then
    if (( max == 1 )); then printf '…'; else printf '%s…' "${s:0:max-1}"; fi
  else
    printf '%s' "$s"
  fi
}

ui_ok()   { printf '  %s✓%s %s%s%s\n' "$C_GREEN" "$C_RESET" "$C_WHITE" "$*" "$C_RESET"; }
ui_warn() { printf '  %s!%s %s%s%s\n' "$C_AMBER" "$C_RESET" "$C_WHITE" "$*" "$C_RESET"; }
ui_err()  { printf '  %s✗%s %s%s%s\n' "$C_RED" "$C_RESET" "$C_WHITE" "$*" "$C_RESET"; }
ui_info() { printf '  %s◇%s %s%s%s\n' "$C_BLUE" "$C_RESET" "$C_GRAY" "$*" "$C_RESET"; }
ui_step() { printf '  %s›%s %s%s%s\n' "$C_BLUE" "$C_RESET" "$C_GRAY" "$*" "$C_RESET"; }

human_short() {
  awk -v k="${1:-0}" 'BEGIN {
    split("B K M G T", u, " "); i = 1; n = k + 0
    while (n >= 1024 && i < 5) { n /= 1024; i++ }
    if (i == 1) printf "%d%s", n, u[i];
    else if (n >= 10) printf "%.0f%s", n, u[i];
    else printf "%.1f%s", n, u[i];
  }'
}

pct_of() {
  awk -v a="${1:-0}" -v b="${2:-0}" 'BEGIN {
    if (b + 0 <= 0) { print 0; exit }
    p = int((a * 100 / b) + 0.5)
    if (p < 0) p = 0
    if (p > 100) p = 100
    print p
  }'
}

color_for_pct() {
  # generic fallback
  local pct=${1:-0}
  [[ $pct =~ ^[0-9]+$ ]] || pct=0
  if (( pct >= 85 )); then printf '%s' "$C_RED"
  elif (( pct >= 65 )); then printf '%s' "$C_AMBER"
  else printf '%s' "$C_GREEN"; fi
}

color_for_metric() {
  local label=$1 pct=${2:-0}
  [[ $pct =~ ^[0-9]+$ ]] || pct=0
  case "$label" in
    ram)
      if (( pct >= 55 )); then printf '%s' "$C_RED"
      elif (( pct >= 35 )); then printf '%s' "$C_AMBER"
      else printf '%s' "$C_GREEN"; fi
      ;;
    swap)
      if (( pct >= 75 )); then printf '%s' "$C_RED"
      elif (( pct >= 30 )); then printf '%s' "$C_AMBER"
      else printf '%s' "$C_GREEN"; fi
      ;;
    cpu|disk|*)
      color_for_pct "$pct"
      ;;
  esac
}

ui_meter() {
  local pct=${1:-0} width=${2:-10} color=${3:-} i filled out=''
  [[ $pct =~ ^[0-9]+$ ]] || pct=0
  (( pct < 0 )) && pct=0
  (( pct > 100 )) && pct=100
  filled=$((pct * width / 100))
  [ -n "$color" ] || color=$(color_for_pct "$pct")
  for ((i = 0; i < width; i++)); do
    if (( i < filled )); then out+='━'; else out+='─'; fi
  done
  printf '%s%s%s' "$color" "$out" "$C_RESET"
}

ui_metric() {
  local label=$1 pct=$2 detail=${3:-} cols barw max color
  cols=$(ui_cols)
  if (( cols < 46 )); then barw=6; elif (( cols < 60 )); then barw=8; else barw=10; fi
  max=$((cols - 20 - barw))
  (( max < 6 )) && max=6
  detail=$(ui_fit "$detail" "$max")
  if [ "$detail" = "not configured" ] || [ "$detail" = "N/A" ]; then
    color="$C_GRAY2"
  else
    color=$(color_for_metric "$label" "$pct")
  fi
  printf '  %s│%s %s%-5s%s %s %s%3d%%%s %s%s%s\n' \
    "$C_GRAY2" "$C_RESET" "$C_GRAY" "$label" "$C_RESET" \
    "$(ui_meter "$pct" "$barw" "$color")" "$color" "$pct" "$C_RESET" \
    "$C_GRAY2" "$detail" "$C_RESET"
}

ui_pause() {
  [ -t 0 ] || return 0
  printf '\n  %s↵ enter to return%s ' "$C_GRAY2" "$C_RESET" >&2
  IFS= read -r _ || true
}

# Read a key: prints one of: up down enter quit 1-9 other
ui_read_key() {
  local k1 k2 k3 k4
  IFS= read -rsn1 k1 || { printf 'quit'; return 0; }

  if [[ "$k1" == $'\x1b' ]]; then
    # Read escape sequence one byte at a time with timeout to avoid hanging.
    IFS= read -rsn1 -t 0.20 k2 || { printf 'other'; return 0; }
    if [[ "$k2" == '[' ]]; then
      IFS= read -rsn1 -t 0.20 k3 || { printf 'other'; return 0; }
      case "$k3" in
        A) printf 'up'; return 0 ;;
        B) printf 'down'; return 0 ;;
        C|D|H|F) printf 'other'; return 0 ;;
        [0-9])
          # Consume longer CSI sequences (e.g. 1~, 6~, mouse/params).
          while IFS= read -rsn1 -t 0.02 k4; do
            [[ "$k4" =~ [A-Za-z~] ]] && break
          done
          printf 'other'; return 0
          ;;
        *)
          # Unknown CSI; drain any trailing CSI bytes.
          while IFS= read -rsn1 -t 0.02 k4; do
            [[ "$k4" =~ [A-Za-z~] ]] && break
          done
          printf 'other'; return 0
          ;;
      esac
    elif [[ "$k2" == 'O' ]]; then
      IFS= read -rsn1 -t 0.20 k3 || { printf 'other'; return 0; }
      case "$k3" in
        A) printf 'up'; return 0 ;;
        B) printf 'down'; return 0 ;;
        *) printf 'other'; return 0 ;;
      esac
    else
      # Alt-key or unknown escape; drain quickly.
      while IFS= read -rsn1 -t 0.01 k4; do :; done
      printf 'other'; return 0
    fi
  fi

  case "$k1" in
    '') printf 'enter' ;;
    q|Q) printf 'quit' ;;
    [1-9]) printf '%s' "$k1" ;;
    k) printf 'up' ;;
    j) printf 'down' ;;
    *) printf 'other' ;;
  esac
}
