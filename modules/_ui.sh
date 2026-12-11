#!/usr/bin/env bash
# _ui.sh - render functions for os-omo control center.
# Depends on _lib.sh and menu variables from _common.sh.

render_header() {
  local cols sysline
  cols=$(ui_cols)
  sysline="${os_name:-Linux} · ${env_name:-host} · ${arch:-$(uname -m)}"
  ui_title "OS-OMO" "${timestamp:-}"
  ui_line "$(ui_fit "$sysline" "$((cols - 6))")"
}

render_system() {
  printf '\n'
  ui_section "system"
  ui_metric "cpu" "${load_pct:-0}" "${load_short:-0.0} load / ${cores:-1}c"
  ui_metric "ram" "${mem_pct:-0}" "$(human_short $(( (${m_used:-0}) * 1024 ))) / $(human_short $(( (${m_total:-0}) * 1024 )))"
  if (( ${s_total:-0} > 0 )); then
    ui_metric "swap" "${swap_pct:-0}" "$(human_short $(( (${s_used:-0}) * 1024 ))) / $(human_short $(( (${s_total:-0}) * 1024 )))"
  else
    ui_metric "swap" 0 "not configured"
  fi
  ui_metric "disk" "${d_pct:-0}" "$(human_short $(( (${d_used:-0}) * 1024 ))) / $(human_short $(( (${d_total:-0}) * 1024 )))"
}

render_menu() {
  local sel=${1:-0} i n=${#menu_titles[@]}
  printf '\n'
  ui_section "control center"
  for ((i = 0; i < n; i++)); do
    if (( i == sel )); then
      printf '  %s│%s %s›%s %s%d%s  %s%s%s\n' \
        "$C_GRAY2" "$C_RESET" "$C_BLUE" "$C_RESET" \
        "$C_BLUE2$C_BOLD" "$((i + 1))" "$C_RESET" \
        "$C_BOLD$C_WHITE" "${menu_titles[i]}" "$C_RESET"
    else
      printf '  %s│%s   %s%d%s  %s%s%s\n' \
        "$C_GRAY2" "$C_RESET" "$C_GRAY2" "$((i + 1))" "$C_RESET" \
        "$C_WHITE" "${menu_titles[i]}" "$C_RESET"
    fi
  done
}

render_help() {
  local cols
  cols=$(ui_cols)
  printf '\n'
  if (( cols >= 56 )); then
    printf '  %s↑/↓ move · enter run · 1-%d jump · q quit%s\n' "$C_GRAY2" "${#menu_titles[@]}" "$C_RESET"
  else
    printf '  %s↑↓ move · ↵ run · 1-%d · q%s\n' "$C_GRAY2" "${#menu_titles[@]}" "$C_RESET"
  fi
}
