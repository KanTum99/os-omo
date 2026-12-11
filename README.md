# os-omo

Minimal terminal control center for Linux / Ubuntu proot-distro environments.  
Visual direction: clean Vercel-inspired TUI (neutral, precise, blue focus).

## Install

### From a local clone

```bash
git clone https://github.com/<OWNER>/os-omo.git
cd os-omo
bash install.sh
```

### One-liner (after publishing to GitHub)

```bash
curl -fsSL https://raw.githubusercontent.com/<OWNER>/os-omo/main/install.sh | bash
```

After install, the installer launches `os-omo` automatically (interactive terminals).

## Usage

```bash
os-omo            # open control center
status            # alias
os-omo -h         # help
os-omo -d         # deep/report mode (non-interactive)
os-omo --version  # version
```

Controls:
- `↑/↓` or `j/k`: move
- `Enter`: run selected module
- `1-9`: jump
- `q`: quit

## Layout

```text
/root/os-omo/
  bin/
    os-omo          # launcher
    status.sh       # control center runtime
  modules/
    _lib.sh         # UI primitives (colors, layout, keys)
    _ui.sh          # renderers
    _common.sh      # menu definition (single source of truth)
    system/
    services/
    storage/
    network/
    ai/
  config/omo/
  install.sh
  uninstall.sh
  update.sh
  spec.md
```

## Notes

- Respects `NO_COLOR` and non-TTY output.
- No destructive action runs without explicit confirmation.
- `status-proot` is legacy and not used by this repo.
