# OS-OMO Suite — Review Report

**Date:** 2026-12-11
**Reviewer:** automated audit (Big Pickle)
**Scope:** all OS-OMO-related projects on this host
**Recorded at:** `/root/os-omo/REVIEW.md`

> **สรุป (ไทย):** `os-omo` ยังใช้งานไม่ได้จริง — 36 จาก 41 ไฟล์เป็น stub, เมนู 4/5 ตัวเรียกไฟล์ว่าง และตัวcleanerที่ใช้งานได้จริงอยู่ใน path ที่ UI ไม่ได้เรียก (`storage/cleaner.sh` ไม่ใช่ `modules/storage/cleaner.sh`). โปรเจกต์ `status` เดิมสมบูรณ์ที่สุดแต่ผูกกับ Termux; `status-proot` แปลง UI แล้วแต่โมดูลยังเป็น mock. ควรย้ายโค้ดจริงจาก `status` เข้า `modules/` แล้วลบ tree ที่ซ้ำ.

| Project | Path | Role | Lines (shell/py) | Status |
|---|---|---|---|---|
| OS-OMO | `/root/os-omo` | New modular control center | 440 | 🔴 Scaffold — mostly stubs, runtime broken |
| status | `/root/status` | Original Termux control center | 1,614 | 🟢 Reference implementation (Termux-only) |
| status-proot | `/root/status-proot` | Termux → Ubuntu Proot conversion | 520 | 🟡 UI ported, modules mocked |

---

## 1. Executive summary

`/root/os-omo` is a **scaffold, not a working product**. Of its 41 shell files, **36 are TODO/mock stubs**; only `bin/status.sh`, `modules/_lib.sh`, `modules/_ui.sh`, `modules/_common.sh` and `storage/cleaner.sh` contain real code. The UI shell renders, but the control center cannot actually run its features:

- The real cache cleaner exists only at `storage/cleaner.sh`; the path the UI executes (`modules/storage/cleaner.sh`) **does not exist**.
- 4 of the 5 menu entries call 3-line stubs; the 5th calls the missing file.
- `-h` / `-d` flags are documented but **not implemented** (arguments are ignored).
- The tree is **duplicated** between top-level folders and `modules/`, and the copies have drifted.
- Install / uninstall / update are unimplemented, the executable hardcodes `/root/os-omo`, and 22 files end with a **literal `\n`** (no real newline).

`/root/status` is the only feature-complete tree, but it is Termux-specific (`getprop`, `$PREFIX`, `/data`). `status-proot` ported the UI but replaced most modules with no-ops, so its smoke test passes without exercising any feature.

**Overall health: 2/10 for os-omo, 8/10 for status (Termux), 4/10 for status-proot.**

---

## 2. Findings — `/root/os-omo` (primary project)

### Critical (P0)

| ID | Finding | Evidence | Impact |
|---|---|---|---|
| OS-01 | `modules/storage/cleaner.sh` is missing but referenced by the UI and `menu_scripts` | `bin/status.sh:65`, `modules/_common.sh:20`; file absent; running option 3 prints `No such file or directory` | Storage menu is broken |
| OS-02 | Menu dispatch hardcodes paths and ignores `menu_scripts` | `bin/status.sh:62-70`; `menu_scripts` declared at `_common.sh:17` but never read | Menu and module list drift apart |
| OS-03 | 4 of 5 menu targets are no-op stubs | `modules/{services/process-guard,new/web,network/port-check,system/monitor}.sh` are `exit 0` | Options 1,2,4,5 do nothing silently |
| OS-04 | `-h` / `-d` are ignored; no argument parsing | `bin/status.sh:1-3` documents usage, but the script never reads `$@`; `status -h` renders the menu | Documented CLI is a lie; `status -d` cannot work |
| OS-05 | Duplicated, drifted source tree | top-level `ai/ network/ new/ services/ storage/ system/ login/` vs `modules/`; all pairs differ; root copies are dead code | Confusion, double maintenance, wrong file edited |
| OS-06 | Stub files contain a literal `\n` and no trailing newline | `install.sh`, `uninstall.sh`, `update.sh`, `modules/_config.sh`, `modules/_logger.sh`, plus 17 more (22 total) | Malformed source; tools/linters choke |
| OS-07 | `_ui.sh` overwrites the palette and defeats `NO_COLOR` / TTY detection | `modules/_ui.sh:3` sets `C_GREEN/C_RED/C_RESET` unconditionally after `_lib.sh` sets them conditionally; piped output still contains 15 ANSI escapes, even with `NO_COLOR=1` | Garbled logs/CI output |
| OS-08 | Cache cleaner is destructive by default | `storage/cleaner.sh:9-18` accepts `--list`/`--go` but treats **no args as clean now**; `43-53` deletes immediately, no confirmation | Running from the menu deletes caches without asking |
| OS-09 | Missing modules claimed by the design docs | `modules/system/hardware.sh`, `modules/system/container.sh`, `modules/new/init.sh`, `modules/new/clone.sh` absent (root copies exist) | Menu descriptions promise files that aren't there |
| OS-10 | No tests | no smoke test anywhere in `os-omo` | Regressions undetected |

### High / Medium (P1)

| ID | Finding | Evidence |
|---|---|---|
| OS-11 | No AI menu entry; `modules/ai/*` and root `ai/*` are orphaned | menu has only system/services/storage/network/login (`_common.sh:3-9`) |
| OS-12 | `bin/os-omo` hardcodes `/root/os-omo/bin/status.sh` | `bin/os-omo:2` |
| OS-13 | Install/uninstall/update unimplemented | `install.sh:2`, `uninstall.sh:2`, `update.sh:2` |
| OS-14 | Config system unused | `config/omo/defaults.conf` is one comment; `_config.sh` is TODO; nothing sources either |
| OS-15 | Header says `Android "26.04"` on Ubuntu; model is empty | `bin/status.sh:47-49`; observed output `· Android "26.04"`; `model=[]` from awk |
| OS-16 | `_report.sh` is a mock; `-d` report unreachable | `modules/_report.sh:2-3`; nothing calls it |
| OS-17 | No `ui_pause` after module run in the main loop | `bin/status.sh:62-70` redraws immediately and wipes module output |
| OS-18 | README is 3 lines; no usage/architecture; no license | `README.md` |
| OS-19 | Docs/version files are executable | `README.md`, `VERSION` are mode 755 |
| OS-20 | `human_kb` copy in `status/_report.sh` has an off-by-one unit bug | `if (i == 1)` should be `i == 2` (`/root/status/bin/modules/_report.sh:114`) |

### Minor (P2)

- `_lib.sh` defines `ui_metric` with 3 args, but callers pass a 4th color argument that is silently ignored (`_ui.sh:15-22`).
- Menu help line is printed twice in the non-interactive path (`bin/status.sh:60-70`), and a literal `\n` leaks into output.
- `cleaner.sh` uses `eval echo "$dir"` (const-only today, but unsafe pattern) and emits Thai-only status strings (`storage/cleaner.sh:59-61`).
- `find ... -delete` removes files but leaves empty directories.
- `storage/cleaner.sh` uses `find` on `~` paths created via string, not `$HOME` expansion audit.
- No CI, no `shellcheck`/`shfmt` config, no `.editorconfig`.

---

## 3. Findings — `/root/status` (Termux reference)

This is the most mature tree and the de-facto reference. It works: header renders device/Android data, and `cleaner`, `kill-heavy`, `ports`, `deep-scan`, `yt-summarizer` are real implementations.

Issues found:

- **`human_kb` unit bug** in `_report.sh:114` (`i == 1` → always decimal, e.g. `2.0MB` instead of `2MB`).
- **Termux coupling**: `cleaner.sh:20` uses `$PREFIX` under `set -u`; missing `PREFIX` aborts; `status.sh:71` and `_report.sh:152` assume `/data`; `getprop` and `termux-battery-status` everywhere.
- **`cleaner.sh:31`** uses GNU `du --exclude`, not guaranteed on Termux/busybox.
- **No smoke test / CI** in this tree.
- Optional deps (`jq`, `yt-dlp`, `lsof`, `curl`) are detected, but `yt-summarizer` hard-fails when `jq`/`yt-dlp` are absent (correct behavior; just noted).
- No install/update scripts here either.

---

## 4. Findings — `/root/status-proot` (Ubuntu conversion)

- **`status -d` is a silent no-op**: `modules/_report.sh` is `exit 0`, yet `status.sh:13` execs it and the smoke test only checks the exit code.
- **Menu mismatch**: `status.sh:50` maps option 5 to `_report.sh`, while `ONBOARDING.md:74` documents `deep-scan.sh` (which does not exist).
- **Mock modules**: `kill-heavy.sh`, `ports.sh`, `yt-summarizer.sh`, `_report.sh` are all 3-line `exit 0` stubs — expected per plan, but the README/onboarding overstate readiness.
- **`BASE` regression**: `status.sh:8` uses `BASE=$(dirname "${BASH_SOURCE[0]}")`; calling through a PATH symlink or from another directory breaks module resolution. The original `status` used `cd ... && pwd`.
- **Smoke test is misleading**:
  - Test 2 (`-d`) passes on a no-op.
  - Test 3 pipes `q` into a non-TTY, so the script takes the non-interactive branch; the interactive menu is never tested.
  - Test 5/6 iterate over `_lib.sh`/`_report.sh` too, so "all modules" includes libraries.
- **Branding/OS mismatch**: still prints `TERMUX CONTROL` and `Android 26.04` (`status.sh:16,84-85`) while running on Ubuntu.
- **No README or installer.**

---

## 5. Cross-project comparison

| Aspect | status | status-proot | os-omo |
|---|---|---|---|
| UI shell | ✅ real | ✅ real | ✅ renders |
| System metrics | ✅ real (Termux) | ✅ real (Linux) | ✅ real |
| Arg parsing | ✅ `-h`, `-d` | ✅ `-h`, `-d` (d = no-op) | ❌ ignored |
| Modules | ✅ real | 🟡 mocked | ❌ stubs / missing |
| Cleaner | ✅ real | ✅ real (ported) | ✅ real but **unreachable** |
| Tests | ❌ | 🟡 false-positive | ❌ |
| Installer | ❌ | ❌ | ❌ |
| Docs | 🟡 comments | 🟡 onboarding | ❌ 3-line README |
| Duplication | low | low | 🔴 high (two trees) |

**Lineage:** `status` (real) → `status-proot` (UI converted, modules mocked) → `os-omo` (repackaged scaffold). Real functionality never made it into `os-omo`; only the cleaner was copied, and to the wrong directory.

**Recorded plan vs reality:** `/root/omo_memory_final.md` claims `modules/storage/cleaner.sh` exists and "all tests pass". It does not exist, and no tests exist in `os-omo`. Treat that memory file as stale.

---

## 6. Recommended remediation (ordered)

### P0 — make it run
1. **Single source of truth:** keep `modules/` only; delete the duplicated top-level directories (`ai/ network/ new/ services/ storage/ system/ login/`), or move them under `modules/` — do not keep both.
2. **Restore the cleaner:** `mv storage/cleaner.sh modules/storage/cleaner.sh` and make it safe (see #4).
3. **Wire the menu to `menu_scripts`** instead of the hardcoded `case`; add a guard that every target exists before rendering.
4. **Implement flags** in `bin/status.sh` (`-h`, `-d`, invalid → exit 2); wire `_report.sh` for `-d`.
5. **Fix the cleaner contract:** default mode must be list/dry-run; require `--go` (or interactive confirm) before deleting; remove `eval`; use `$HOME`, not `~`; drop hard-coded Thai/English mixing or localize.
6. **Honor terminal state:** remove the unconditional color assignments in `_ui.sh`; source colors only from `_lib.sh`.
7. **Fix EOF corruption:** rewrite the 22 files ending in literal `\n` with proper newlines.
8. **Fix header parsing/labels:** correct the `awk -F` model parse and stop calling Ubuntu "Android".

### P1 — make it maintainable
9. Implement `install.sh` / `uninstall.sh` / `update.sh`; install to `~/.local/bin` or `/usr/local/bin`, no hardcoded `/root`.
10. Wire `_config.sh` + `config/omo/defaults.conf` (base dir, colors, cache policy) and `_logger.sh`.
11. Replace `modules/_report.sh` mock with the real report from `status/_report.sh`, ported to Linux.
12. Reconcile `modules/_common.sh` descriptions with the files that actually exist (or add `hardware.sh`, `container.sh`, `init.sh`, `clone.sh`).
13. Add a real README: install, usage, module layout, Termux vs Proot support.
14. Add a smoke test that asserts output (e.g. `-h` contains "usage", each `menu_scripts` target is executable and returns 0, `-d` produces content).

### P2 — quality
15. Fix `status/_report.sh` `human_kb` off-by-one.
16. Guard `$PREFIX` in `status/modules/cleaner.sh`; replace `du --exclude` with a portable filter.
17. Fix `status-proot` `BASE` resolution (`cd "$(dirname ...)" && pwd`), menu→`deep-scan.sh` consistency, and the smoke test's false positives.
18. Add `shellcheck`/`shfmt`, `.editorconfig`, and a CI job.
19. Decide the support matrix: Termux-only, Proot-only, or both (os-omo currently mixes both without a switch).

---

## 7. Repair verification commands (after fixes)

```bash
# structure
for f in $(grep -o '"[a-z/-]*\.sh"' modules/_common.sh | tr -d '"'); do
  test -x "modules/$f" && echo "OK $f" || echo "MISSING $f"
done

# CLI
bash bin/status.sh -h | grep -q usage && echo "help OK"
bash bin/status.sh -d >/dev/null && echo "deep OK"
bash bin/status.sh --bogus; test $? -eq 2 && echo "invalid OK"

# cleaner must be non-destructive without --go
bash modules/storage/cleaner.sh --list >/dev/null && echo "cleaner list OK"

# no ANSI when piped
NO_COLOR=1 bash bin/status.sh </dev/null | grep -q $'\033' && echo "FAIL: ansi leak" || echo "no ansi OK"

# no literal newline escapes
grep -rn '\\n$' --include='*.sh' . && echo "FAIL: literal \\n" || echo "newlines OK"
```

---

## 8. Notification record

- **Review completed:** 2026-12-11
- **Report file:** `/root/os-omo/REVIEW.md`
- **Top action for owner:** decide whether `os-omo` replaces `status-proot`; if yes, port the real `status` modules into `modules/` and delete the duplicated top-level tree.
- **Blocking issues to fix before using the UI:** OS-01 (missing cleaner), OS-03 (stub menu), OS-04 (`-h`/`-d` ignored), OS-05 (duplicate trees).
