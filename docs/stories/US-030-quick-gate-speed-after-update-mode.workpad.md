# US-030 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-030-quick-gate-speed-after-update-mode.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold@c0daff7`

## Plan

- [x] 1. Baseline: `time bash scripts/validate.sh quick` twice with
  shellcheck on `PATH`; per-case times of the hot spots (AC1).
- [x] 2. Profile: subprocess counts of one `deviation-scan.example` run and
  one `install-harness.sh` fresh/update run, and where they come from (AC1).
- [x] 3. Snapshot the current scripts as the differential reference.
- [x] 4. `.harness/deviation-scan.example`: cut forks the profile names (AC2);
  differential run byte-identical; mutation per rewritten rule (AC3).
- [x] 5. `scripts/install-harness.sh`: same (AC2, AC3), including `--update`,
  `--override`, `--dry-run` and the `file://` path.
- [x] 6. Full suite + `validate.sh quick` twice, ≤ 1m40s (AC4, AC5);
  before/after table; supervise; review.

## Acceptance Criteria

- [x] AC1 baseline (≥2 runs) and profile of both scripts recorded
- [x] AC2 hot spots create fewer processes, citing the profile
- [x] AC3 differential runs byte-identical; each rewritten rule killed by a mutation
- [x] AC4 all 45+ cases registered and green; Linux CI run 49321085788 green
- [x] AC5 `real` ≤ 1m40s in two consecutive runs; before/after table

## Validation

- [x] `bash scripts/validate.sh quick` (shellcheck on `PATH`) — whole gate, timing
- [x] `TESTS_ONLY=<case> bash tests/run.sh` — per rewritten rule, green then red under mutation
- [x] differential run old vs new — byte-identical behavior
- [x] `gh run watch <id> --exit-status` — Linux CI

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

- 2026-12-14: Synced main with origin/main. Result: clean. HEAD: c0daff7
- 2026-12-14: Intake: normal lane, 2 flags (Existing behavior,
  Cross-platform), no hard gate. Human chose scope "deviation-scan +
  installer" (not the test fixtures). todo → in_progress.
- 2026-12-14: **Baseline (AC1)**, shellcheck on `PATH`, 45 cases, both
  `=== validate:quick passed ===`: real 2m34.5s / user 1m18.1s / sys 4m36.2s;
  real 2m39.9s / user 1m17.4s / sys 4m31.4s. Slower than the 1m46s–1m58s the
  handoff measured earlier the same day: the machine is busier now (CPU ~44%
  from other apps), so before/after are compared on this session's numbers,
  not the handoff's. One fork ≈ 58 ms (10 × `/usr/bin/true` = 581 ms).
- 2026-12-14: **Case times alone (AC1)**, `TESTS_ONLY=<case>`: deviation_scan_
  main_workpad_base 8.2s, untracked_markers 17.7s, fallback_base 19.6s,
  epic_branch 24.5s; install_fresh_and_idempotent 18.2s,
  update_keeps_seeds 39.7s, merge_keeps_own_content 13.3s, tilde_target
  12.5s, drive_target 24.7s, update_needs_install 3.1s.
- 2026-12-14: **Profile (AC1)**, method: `bash -x` trace, first word of each
  command, builtins filtered out, then counted.
  - `deviation-scan.example`, one run on a 1-packet fixture: ~40 externals
    (17 `grep`, 7 `git`, 4 `sort`, 4 `sed`, `tr`, `head`, `awk`, `basename`,
    `dirname`, `pwd`) plus ~15 `$(...)` subshells ≈ 55 processes ≈ 2.5–3 s.
    Scales with packets: in_progress branch `field_status` = 3–4 per
    packet; story-branch `packet_id` + `packet_epic` ≈ 8 per packet. Scales
    with changed files: `grep -qxF` membership, `added` (comsub + group +
    2 git + 2 grep), `hit` (comsub + printf + 2 grep), `sed` indent ≈ 11 per
    file. Fixed: workpad SHA = comsub + grep + head + grep.
  - `install-harness.sh --yes` (fresh, local): 51 `dirname` (each in a
    `$(...)`), 49 `mkdir -p`, 49 `cp` ≈ 200 processes, 8.2 s under `-x`.
    `--update` (local): 43 `cmp` (1 per file, needed). Remote `--update`
    adds per file `$(mktemp)` + `curl` + `rm` (curl needed).
  - Chosen cuts (AC2): scan — builtins for membership, basename/dirname,
    id/epic extraction, counting, indenting, workpad SHA; one awk for all
    packet statuses; one grep for `^\+` but not `^\+\+\+`; `grep -v
    DEVIATION:` as a `case`. Every regex on file *content* stays in grep
    (binary/encoding behavior, consumer-customised MARKER_RE). Installer —
    `make_parent` (builtin `${p%/*}`, `mkdir` only when missing) for the
    three per-file `mkdir -p "$(dirname …)"`; one reused temp file for
    remote `--update` downloads, removed by an EXIT trap.
  - Bash 3.2 compatible (installer runs via `curl | bash` on macOS):
    no `mapfile`, no associative arrays.
- 2026-12-14: Scan rewritten. Cases alone: 6.5 / 10.8 / 12.2 / 15.2 s (from
  8.2 / 17.7 / 19.6 / 24.5). On a copy of this repo (31 packets), min of 5:
  old 6.86 s, new 2.35 s.
- 2026-12-14: **Scan differential (AC3)**: scratch `diff-scan.sh`, 41
  scenarios (all four test scenarios plus padded/CRLF/tab statuses, empty
  and status-less packets, `done` packet with a later `in_progress` line,
  untracked `++` lines / CRLF / no EOL / empty / Latin-1 / NUL / spaces in
  path, `LANG=C`, tracked commit + staged + unstaged + rename + delete,
  DEVIATION_BASE=HEAD/bogus, workpad long hex / last line without newline,
  every branch form, STORY_DIR, no docs/stories, custom MARKER_RE matching
  empty lines, this repo with widened SOURCE_RE): stdout, rc and stderr
  identical in all 41. The only stderr difference is bash's own `ignored
  null byte` warning (NUL file), which names the script line (158 → 190);
  normalised before comparing.
- 2026-12-14: **Scan mutations (AC3)**: scratch `mutate_scan.py`, exact
  (old, new) pairs, `count == 1` asserted, file reread to confirm applied,
  restored after each. 18/18 killed. By `tests/run.sh` (T): untracked and
  declared membership, execplan → bundle id, id regex, epic regex,
  ambiguous-id count, epic folder listing, awk per-file reset, workpad HEAD
  regex, DEVIATION: exemption. By the differential (D), because no case
  checks them: awk first status line only (`done` packet with a later
  `in_progress` line), status whitespace removal (padded status), first
  `HEAD:` wins (long-hex line before the real one), `+++` filter (`++TODO`
  content), trailing blank-line trim, `+` → indent, `indent()` helper,
  execplan → STORY_DIR (M18: its planned T killer survived, since the case
  checks only the `…/US-007-big` prefix; D kills it through the bundle's
  design.md declaration).
- 2026-12-14: **Installer differential (AC3)**: scratch `diff-install.sh`, two
  source trees (old/new installer) and two remote copies over `file://`,
  17 stateful scenarios: fresh, rerun (conflict stop), `--merge`,
  `--override`, `--force`, `--force --override`, `--update --dry-run`,
  `--update` (seeds edited, managed file edited, seed and skill deleted,
  CRLF file), `--update` no-op, `--update` on a non-install, `--dry-run`,
  path with a space, remote fresh / `--update --dry-run` / `--update` /
  download failure / `--override`. Output (paths and backup timestamp
  normalised), rc, target tree (path, -x, md5) and temp files left behind
  are identical in all 17. The one temp file left on the download-failure
  run is the pre-existing `merge_claude_md` `mktemp`, the same in old and
  new.

- 2026-12-14: **Installer mutations (AC3)**: scratch `mutate_install.py`,
  8/8 killed. T: `make_parent` creates the missing folder and takes the
  parent (`install_fresh_and_idempotent`), update backup folder and temp
  created before download (`install_update_keeps_seeds`). D (full
  differential): `--force` backup folder (`--force --override` scenario),
  temp reused / removed at exit / created once (temp files left behind).
- 2026-12-14: **Timing (AC5)**, `time bash scripts/validate.sh quick`,
  shellcheck on `PATH`, all `=== validate:quick passed ===`, 45 cases:

  | Run | Scripts | real | user | sys |
  | --- | --- | --- | --- | --- |
  | baseline 1 | old | 2m34.5s | 1m18.1s | 4m36.2s |
  | baseline 2 | old | 2m39.9s | 1m17.4s | 4m31.4s |
  | after 1 | new | 1m23.5s | 0m51.2s | 3m02.5s |
  | after 2 | new | 1m24.1s | 0m49.7s | 2m59.2s |
  | control (right after) | old, put back temporarily | 1m35.0s | 1m03.2s | 3m44.9s |

  The baselines ran while the machine was busier, so the comparable
  number is the control: same conditions, old scripts back in place, then
  restored (`cmp` against the new copies). The story cuts about 11 s real
  and 45 s sys off the rung (about 12%); both "after" runs are ≤ 1m40s.

- 2026-12-14: **Supervise** (`harness-supervise`, fresh subagent, range
  c0daff7..6d3390f): Declared Files match (5 touched, all declared;
  `tests/run.sh` untouched); Deviations none; `validate.sh quick` rerun
  `=== validate:quick passed ===`, 45 cases, real 1m31.8s; reference copies
  byte-identical to `c0daff7`; differentials rerun `runs=41 diffs=0` and
  `runs=17 diffs=0`; no L3 category touched; no ledger row. Not rerun by
  supervise: the mutation scripts (they rewrite tracked files in place), so
  18/18 and 8/8 rest on this workpad. Linux CI pending until push.
  in_progress → human_review.

- 2026-12-14: Human approved in chat ("duyet"). human_review → merging.

- 2026-12-14: Pushed c0daff7..d678ec0 (`harness-git-push`: gate green,
  secret-scan clean). Linux CI `quick` run 49321085788 green. merging → done.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
