#!/usr/bin/env bash
set -euo pipefail

# os-omo installer
# Usage:
#   bash install.sh
#   curl -fsSL https://raw.githubusercontent.com/<OWNER>/<REPO>/main/install.sh | bash

REPO_URL="${OS_OMO_REPO:-https://github.com/<OWNER>/os-omo.git}"
INSTALL_DIR="${OS_OMO_HOME:-$HOME/.local/share/os-omo}"
BIN_DIR="${OS_OMO_BIN:-$HOME/.local/bin}"
PROFILE_FILE="${OS_OMO_PROFILE:-$HOME/.profile}"

info() { printf '  [os-omo] %s\n' "$*"; }
ok()   { printf '  [os-omo] ✓ %s\n' "$*"; }
warn() { printf '  [os-omo] ! %s\n' "$*"; }
err()  { printf '  [os-omo] ✗ %s\n' "$*" >&2; }

need_cmd() { command -v "$1" >/dev/null 2>&1; }

detect_source_dir() {
  local src="${BASH_SOURCE[0]:-}"
  if [ -n "$src" ] && [ -f "$src" ]; then
    local dir
    dir=$(cd "$(dirname "$src")" && pwd)
    if [ -f "$dir/bin/status.sh" ] && [ -f "$dir/modules/_lib.sh" ]; then
      printf '%s' "$dir"
      return 0
    fi
  fi
  # Also support running from inside the repo cwd
  if [ -f "./bin/status.sh" ] && [ -f "./modules/_lib.sh" ]; then
    pwd
    return 0
  fi
  return 1
}

ensure_path_line() {
  local line='export PATH="$HOME/.local/bin:$PATH"'
  mkdir -p "$(dirname "$PROFILE_FILE")"
  touch "$PROFILE_FILE"
  if ! grep -Fq '.local/bin' "$PROFILE_FILE" 2>/dev/null; then
    printf '\n# os-omo\n%s\n' "$line" >> "$PROFILE_FILE"
    info "Added ~/.local/bin to PATH in $PROFILE_FILE"
  fi
}

install_from_dir() {
  local src="$1"
  mkdir -p "$BIN_DIR"
  mkdir -p "$(dirname "$INSTALL_DIR")"

  # If installing from an existing installed location, nothing to copy.
  if [ "$(cd "$src" && pwd)" = "$(cd "$INSTALL_DIR" 2>/dev/null && pwd || echo __none__)" ]; then
    :
  else
    rm -rf "$INSTALL_DIR"
    cp -r "$src" "$INSTALL_DIR"
  fi

  chmod +x "$INSTALL_DIR/bin/os-omo" "$INSTALL_DIR/bin/status.sh" "$INSTALL_DIR/install.sh" 2>/dev/null || true
  find "$INSTALL_DIR/modules" -type f -name '*.sh' -exec chmod +x {} \; 2>/dev/null || true

  ln -sf "$INSTALL_DIR/bin/os-omo" "$BIN_DIR/os-omo"
  ln -sf "$INSTALL_DIR/bin/os-omo" "$BIN_DIR/status"

  ensure_path_line
  export PATH="$BIN_DIR:$PATH"
}

install_from_github() {
  local tmp
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/os-omo.XXXXXX")
  trap 'rm -rf "$tmp"' EXIT
  info "Downloading os-omo from GitHub..."
  if need_cmd git; then
    git clone --depth 1 "$REPO_URL" "$tmp/os-omo" >/dev/null 2>&1 || {
      err "git clone failed: $REPO_URL"
      err "Set OS_OMO_REPO to your repository URL."
      exit 1
    }
  elif need_cmd curl && need_cmd tar; then
    local tar_url="${REPO_URL%.git}/archive/refs/heads/main.tar.gz"
    curl -fsSL "$tar_url" -o "$tmp/os-omo.tar.gz" || {
      err "Download failed: $tar_url"
      err "Set OS_OMO_REPO to your repository URL."
      exit 1
    }
    mkdir -p "$tmp/os-omo"
    tar -xzf "$tmp/os-omo.tar.gz" -C "$tmp/os-omo" --strip-components=1
  else
    err "Need git, or curl+tar to install from GitHub."
    exit 1
  fi
  install_from_dir "$tmp/os-omo"
}

main() {
  info "Installing os-omo..."
  mkdir -p "$BIN_DIR"

  local src=""
  if src=$(detect_source_dir); then
    info "Source: $src"
    install_from_dir "$src"
  else
    install_from_github
  fi

  if [ -x "$BIN_DIR/os-omo" ] && [ -L "$BIN_DIR/status" -o -x "$BIN_DIR/status" ]; then
    ok "Installed command: os-omo"
    ok "Installed command: status"
    ok "Install dir: $INSTALL_DIR"
  else
    err "Install failed: commands were not created."
    exit 1
  fi

  # When piped via curl|bash, stdin is not a TTY - but stdout may be.
  # Only auto-launch when we have a real terminal.
  if [ -t 0 ] && [ -t 1 ]; then
    printf '\n'
    exec "$BIN_DIR/os-omo"
  else
    ok "Done. Open a terminal and run: os-omo"
  fi
}

main "$@"
