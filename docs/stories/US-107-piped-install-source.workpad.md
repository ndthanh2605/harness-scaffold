# US-107 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-107-piped-install-source.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/us-107@121e1c3`

## Plan

- [x] Add `install_piped_ignores_cwd_checkout` to `tests/run.sh` (and `ALL_CASES`); run it red on the unfixed script
- [x] Guard the checkout detection in `scripts/install-harness.sh` on `BASH_SOURCE[0]` being a regular file
- [x] Targeted cases + shellcheck; matrix row

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

None.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-26: Opened by the orchestrator from a supervise finding (pre-existing bug, reproduced by a reviewer). Lane: normal.
- 2026-12-26: Red before the fix (`TESTS_ONLY=install_piped_ignores_cwd_checkout bash tests/run.sh` on the unfixed script):
  `FAIL: install_piped_ignores_cwd_checkout: install-harness.sh --update (piped from <project>/scripts): expected output containing 'Harness source: file:///C:/Users/Hypocrite/AppData/Local/Temp/tmp.7Zdx0IL5rl/fx.55041', got: skip     .gitattributes (managed block already current)  Done. Created: 0, updated: 0, skipped: 7.`
- 2026-12-26: Green after the fix: `install_piped_ignores_cwd_checkout`, `cdpath_root_lookup`, `install_gitattributes_every_mode`, `install_source_problems`, `install_remote_source` all ok; `script_conventions*` ok; `shellcheck scripts/install-harness.sh tests/run.sh` clean. `bash scripts/validate.sh quick` passed (5 n/a skips, Windows).
- Decision (orchestrator's delegate): the guard is "`BASH_SOURCE[0]` non-empty and a regular file", so `bash <(curl ...)` (`/dev/fd/N`) also counts as remote. The `SCRIPT_PATH` fallback to `$0` stays for the later uses of `SCRIPT_DIR`.
- Decision (orchestrator's delegate): no doc change. `docs/ADOPTION.md` and the `--help` "Source:" text already say a `curl | bash` run downloads from `HARNESS_SOURCE_BASE_URL`; they never described the bug.
- Decision (orchestrator's delegate): the base is the fixture folder itself as a `file://` URL (`file_url`, as `install_remote_source` does), not a `git archive`: the marker appended to the base's `scripts/README.md` proves which source was used.

## Confusions

<!-- only include when something was genuinely unclear during execution -->

## Supervise (2026-12-26)

Independent `harness-supervise` pass over bc364e8 (fresh agent, worktree `us-107-supervise`).

**Verified (L0–L2):**

- Declared Files: `git diff --name-only bc364e8^..bc364e8` lists the five declared files, nothing else.
- Deviations: "None."; nothing open.
- Rerun on Windows Git Bash: the five Validation cases `ok`, "all 5 case(s) passed"; `shellcheck scripts/install-harness.sh tests/run.sh` clean; `harness-check.sh` exit 0.
- Rerun on Linux (WSL, a `git archive` copy; `scripts/wsl-gate.sh` passes no `TESTS_ONLY`, so it was run by hand): the same five cases pass.
- Red before, re-proved on a scratch copy with the parent's `install-harness.sh`: `install_piped_ignores_cwd_checkout` fails with `updated: 0` and no `Harness source: file://...` line, as the workpad says.
- Reverse leg is meaningful: with the local branch disabled (`if false &&`) the case fails (`--dry-run (from a checkout file): expected exit 0, got 1`, curl to the dead base).
- Order of operations: `physical_dir` returns to the start folder (`leave_dir`) before the guard, so a relative `BASH_SOURCE[0]` is tested from the caller's folder; CDPATH cannot move it (`physical_dir` clears it; `leave_dir` uses an absolute path).
- Invocation matrix with a dead `HARNESS_SOURCE_BASE_URL`, fixed script: absolute path, relative path from another folder, `cd scripts && bash install-harness.sh`, `./install-harness.sh`, CDPATH set (incl. a CDPATH entry holding a `scripts/` decoy), `C:/...` mixed path, `. ./install-harness.sh` all copy the checkout; `bash -s` from stdin and `bash -c "$(cat ...)"` go remote (the fix). `bash <(...)` goes remote, as it did before (`/dev/fd/..` never held `CLAUDE.md`), so ADOPTION.md and `--help` ("Run any other way (curl | bash), it downloads") stay true. A symlink to the script (WSL) goes remote, before and after: `SCRIPT_DIR` is the link's folder; unchanged and undocumented. `sh install-harness.sh` (dash) stops on a syntax error at line 243, before and after; bash-only is the documented convention.
- AC1 (piped from `<project>/scripts` with a pinned `file://` base prints the base and installs its files), AC2 (checkout file with a dead base copies the checkout and never names the base), AC3 (the four existing install cases pass): met.
- Shipped text cites no story number, ledger id or ROADMAP: the new comment at `scripts/install-harness.sh:1230-1232` is clean.

**Needs your decision:**

- Same-class residual, not a regression: a checkout file named by a Windows backslash path (`bash 'C:\...\scripts\install-harness.sh'`, as typed from PowerShell or cmd) is a regular file, so it passes the new guard, but `split_path` (`scripts/install-harness.sh:1222`) finds no `/` and gives `.`: the current folder stands in for the script's folder. From `<project>/scripts` a `--update --dry-run` with a dead base prints `Harness source: <project>` (reproduced); from any other folder it goes remote instead of copying the checkout. Identical before the fix. Fix: normalize the path first (`expand_path "$SCRIPT_PATH"`, which already runs `cygpath -u` on a drive path) before `split_path`, plus a Windows-only case. Ledger `piped-install-reads-cwd-as-checkout` (count 2).
- Missing or partial: none.
- Wrong: none.
- Not asked for: none.
- L3: none. Evidence gap disclosed by the packet: the full suite was left to the orchestrator (not rerun here).

### Supervise fix (2026-12-26, orchestrator)

- Finding 1 (a backslash drive path, `bash C:\...\install-harness.sh`, read
  its folder as `.`): `SCRIPT_PATH` goes through `expand_path` (cygpath) when
  it is a drive path, before `split_path`. Same class as this story, so fixed
  here (decided by the orchestrator).
- Proof: `install_piped_ignores_cwd_checkout` gained a Windows-only step that
  runs the checkout file by its backslash path from `<project>/scripts` with a
  dead base. Red before the fix: "expected output containing 'Harness source:
  /c/Users/.../fx.2709', got: ... Done. Created: 0, updated: 0, skipped: 7."
  Green after; the 4 nearby install cases, the 3 script-convention cases and
  shellcheck clean.

### Second supervise and fix (2026-12-26, orchestrator)

- Re-review of b4ac82b: the drive-path fix is correct for `C:\...` and
  `C:/...`; the new step fails without it (red reproduced on a scratch copy).
- Finding: a relative backslash path (`bash scripts\install-harness.sh` from
  the checkout root) still read its folder as `.` and fell back to the remote
  base. Fixed: any `SCRIPT_PATH` with a backslash goes through `cygpath -u`
  where cygpath exists; without it a backslash stays part of a file name.
- Proof: a second Windows-only step in `install_piped_ignores_cwd_checkout`.
  Red before the fix ("expected exit 0, got 1 ... Could not download
  http://127.0.0.1:9/dead-base/CLAUDE.md"), green after; the 4 nearby install
  cases and shellcheck clean. The Windows steps run only on Windows; Linux CI
  skips them.
- Not covered by a test: UNC script paths (`\\server\share\...`); they take
  the same cygpath branch.
