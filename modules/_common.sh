#!/usr/bin/env bash
# _common.sh - menu definition for os-omo.
# Keep this as the single source of truth for the control center menu.

menu_titles=(
  "system"
  "services"
  "storage"
  "network"
  "ai"
)

menu_desc=(
  "monitor · hardware · container"
  "process guard · health check"
  "analyzer · cleaner (reclaim)"
  "inspector · port check · api check"
  "diagnostics · model · provider"
)

menu_scripts=(
  "system/monitor.sh"
  "services/process-guard.sh"
  "storage/menu.sh"
  "network/port-check.sh"
  "ai/diagnostics.sh"
)
