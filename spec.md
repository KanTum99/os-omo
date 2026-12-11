# os-omo — Product Spec

## 1. Product

- **Name:** `os-omo`
- **Type:** Terminal control center (TUI) for Linux / Ubuntu proot-distro environments
- **Scope:** Local system visibility and safe maintenance actions. No fake metrics, no fake growth/content features, no cloud/product marketing surface.

## 2. Canonical Command & Paths

| Item | Canonical value |
|---|---|
| Project root | `/root/os-omo` (source of truth) |
| Main entrypoint | `bin/os-omo` |
| UI runtime | `bin/status.sh` |
| Shared UI library | `modules/_lib.sh` |
| Shared menu config | `modules/_common.sh` |
| Feature modules | `modules/<domain>/<action>.sh` |
| Config (reserved) | `config/omo/defaults.conf` |
| Main command (installed) | `os-omo` |
| Compatibility alias (optional) | `status` → `os-omo` |

**Command contract (must exist):**

```bash
os-omo            # launch interactive control center
os-omo -h         # show usage
os-omo -d         # run deep/report mode (non-interactive)
os-omo --version  # print version from VERSION
```

Rules:
- No hardcoded absolute runtime path inside the installed command; resolve relative to the script location.
- `modules/` is the only executable module tree. No duplicate top-level feature trees.
- Every menu item must point to a real, executable file declared in `modules/_common.sh`.

## 3. Visual & Brand Direction (Vercel-inspired)

This is the primary design direction for `os-omo`. The interface should feel like a Vercel product translated into a terminal: calm, precise, high-contrast, and intentionally minimal.

### 3.1 Brand Principles

1. **Black/white first, color second.** The UI is mostly neutral. Color is functional, not decorative.
2. **Clarity over decoration.** Every glyph, label, and color must carry meaning.
3. **Quiet confidence.** No loud banners, no emoji spam, no rainbow palettes, no "hacker" aesthetics.
4. **Precision.** Alignment, spacing, and wording are consistent across every screen.
5. **Fast scan.** A user should understand system state in under 3 seconds.
6. **Truthful UI.** Only show real data from the host. Empty/unknown values are labeled honestly (`N/A`, `not configured`), never faked.

### 3.2 Visual Tone

- **Reference tone:** Vercel / Next.js / Geist-like clarity — monochrome foundation, sharp typographic hierarchy, subtle gray structure lines, a single accent for focus.
- **Terminal translation:** use spacing, weight (bold/dim), and restrained ANSI color to mimic a clean product layout.
- **Feel:** premium, technical, calm.
- **Avoid:** neon green-on-black clichés, dense ASCII art logos, excessive box-drawing, animated noise, unrelated gradients.

### 3.3 Color System (Terminal Tokens)

Use a small token set. Do not hardcode random colors per screen.

| Token | Role | ANSI intent | Usage |
|---|---|---|---|
| `bg` | Canvas | terminal default | Keep background unchanged |
| `fg` | Primary text | bright white / default bold | Titles, selected item, primary values |
| `muted` | Secondary text | gray 244-250 | Labels, hints, separators, descriptions |
| `line` | Structure | gray 244 | Dividers, left rail `│`, rules |
| `accent` | Focus / brand | Vercel-like blue (`38;5;39` / `75`) | Brand mark, selected cursor, active key hints, focus |
| `ok` | Healthy | muted green (`38;5;42`) | Success, low-usage metrics |
| `warn` | Attention | amber (`38;5;214`) | Medium usage / caution |
| `danger` | Critical | restrained red (`38;5;203`) | High usage / errors |
| `none` | No color mode | empty | When `NO_COLOR` is set or not a TTY |

**Color rules:**
- Default screen is neutral (`fg` + `muted` + `line`) with one `accent` family.
- Never use more than 1 accent color at a time. Blue is the only brand accent.
- Green/amber/red are reserved for status meaning only (metrics, result states).
- Respect `NO_COLOR` and non-TTY output: disable all ANSI styling.
- Avoid pure saturated colors except the small blue accent; prefer soft 256-color tones.

### 3.4 Metric Status Colors (Fixed)

Metric bars/percentages must use status color by threshold. This is intentional for constrained Linux/proot environments.

| Metric | Green (ok) | Amber (warn) | Red (danger) | Example (target) |
|---|---|---|---|---|
| `cpu` | < 65% | 65-84% | >= 85% | `2%` → green |
| `ram` | < 35% | 35-54% | >= 55% | `59%` → red |
| `swap` | < 30% | 30-74% | >= 75% | `64%` → amber/orange |
| `disk` | < 65% | 65-84% | >= 85% | `37%` → green |

Rules:
- `ram` uses stricter thresholds because memory pressure degrades proot sessions early.
- `swap` uses warning color early (amber from 30%) because swap activity indicates memory pressure.
- `disk` and `cpu` use the default threshold.
- When a value is unknown (`N/A` / not configured), render neutral/muted (no false danger color).

### 3.5 Typography & Hierarchy (Terminal)

Simulate product typography through text treatment:

| Level | Treatment | Example |
|---|---|---|
| Brand / Title | bold white + blue mark | `▲ OS-OMO` |
| Section label | muted lowercase label | `system`, `control center` |
| Primary value | white / status color | `42%`, `1.2G / 3.8G` |
| Secondary detail | muted gray | `load / 8c`, `not configured` |
| Hint / help | dim gray, single line | `↑/↓ move · enter run · q quit` |

Rules:
- One title per screen.
- Section labels are short, lowercase, and stable.
- No ALL CAPS except small inline key hints when needed (`N/A` is allowed).
- Keep descriptions factual and short.

### 3.6 Layout System

The layout uses a left rail and consistent gutters, similar to Vercel's clean column rhythm.

**Global frame:**

```text
  ▲ OS-OMO  14:20:03
  │ Ubuntu 24.04 · proot · aarch64

  ◇ system
  │ cpu   ━━──────  24%  0.42 load / 8c
  │ ram   ━━━━────  48%  1.2G / 2.4G
  │ swap  ────────   0%  not configured
  │ disk  ━━━─────  39%  12G / 32G

  ◇ control center
  │ › 1  system
  │   2  services
  │   3  storage
  │   4  network
  │   5  ai

  ↑/↓ move · enter run · 1-9 jump · q quit
```

**Layout rules:**
- Left padding: 2 spaces.
- Rail glyph: `│` for content rows, `◇` for section heads, `▲` for brand mark.
- Selected row uses blue `›` cursor + bold white label; unselected rows stay calm.
- Keep one blank line between major sections.
- Max content width: 80 columns. Fit/trim gracefully on narrow terminals.
- Control center menu shows label only (no inline descriptions) to keep the main screen calm and stable.
- No nested boxes. Use whitespace and the left rail instead.

### 3.7 Iconography & Glyphs

Use a minimal, consistent glyph set:

| Glyph | Meaning |
|---|---|
| `▲` | Brand/app mark |
| `◇` | Section |
| `│` | Rail / structure |
| `›` | Selection / action |
| `✓` | Success |
| `!` | Warning |
| `✗` | Error |
| `↵` | Input/return hint |
| `━` / `─` | Meter filled / empty |

Do not introduce other decorative symbols.

### 3.8 Motion & Interaction

- No animation loops. The TUI redraws on input/state change only.
- Navigation is immediate and predictable.
- Interactive controls: `↑/↓` move, `Enter` run, `1-9` jump, `q` quit/back.
- After a module runs, pause with a clear return hint: `↵ enter to return`.
- Destructive actions never run by default; they require explicit confirmation or `--go`.

## 4. Information Architecture (Menu)

The menu is product structure, not a dumping ground. Only real modules appear.

| # | Key | Label | Description | Module |
|---|---|---|---|---|
| 1 | system | `system` | monitor · hardware · container | `modules/system/monitor.sh` |
| 2 | services | `services` | process guard · health check | `modules/services/process-guard.sh` |
| 3 | storage | `storage` | cleaner · analyzer | `modules/storage/cleaner.sh` |
| 4 | network | `network` | inspector · port check · api check | `modules/network/port-check.sh` |
| 5 | ai | `ai` | diagnostics · model · provider | `modules/ai/diagnostics.sh` |

Notes:
- Labels shown in UI may stay minimal; descriptions must match real available actions.
- If a module is not implemented, it must not appear as a runnable primary menu item.
- `login`/account is optional and only shown when it has a real function.

## 5. Screen Specs

### 5.1 Home (Control Center)

- Shows brand header, host summary, system metrics, menu, help line.
- Metrics shown: CPU/load, RAM, swap, disk. Only real values.
- Host summary format: `<os> · <env> · <arch>` (example: `Ubuntu 24.04 · proot · aarch64`).
- No "Android" label on Linux/proot systems.

### 5.2 Module Screen

- Same header/rail language.
- Module title + one-line purpose.
- Output is structured as steps/results, not raw noisy logs.
- End state is explicit: success, warning, or error.

### 5.3 Deep/Report Mode (`-d`)

- Non-interactive plain report.
- Same factual data as home, readable in plain text.
- Honors `NO_COLOR`.

## 6. Content Rules

- Product name is always `os-omo` (lowercase in commands, `OS-OMO` as visual brand mark).
- No invented features, no fake growth claims, no fake "AI magic" copy.
- No personal/user data in the UI beyond local system facts.
- Language: English by default for UI labels/code; Thai is allowed in localized messages only when intentionally supported.
- Error messages must say what is missing and what to do next.

## 7. Non-Goals

- No web dashboard.
- No account/growth/marketing content.
- No telemetry or external data collection by default.
- No destructive cleanup without explicit user confirmation.
- No duplicate module trees or mock menu entries.

## 8. Acceptance Checklist (Visual/Brand)

- [ ] Running `os-omo` shows the Vercel-inspired neutral layout (rail + muted labels + blue focus).
- [ ] Only one accent color (blue) is used for focus/brand.
- [ ] Status colors appear only for meaning (ok/warn/danger).
- [ ] `NO_COLOR=1` and piped output contain no ANSI escapes.
- [ ] Layout is readable at 40-80 columns with no broken alignment.
- [ ] All menu entries resolve to real modules.
- [ ] No fake/nonexistent system claims are displayed.
- [ ] Command/path contract (`os-omo`, `-h`, `-d`, `--version`) works.
