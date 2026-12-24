# US-054 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-054-quick-gate-speed-again.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-054-quick-gate-speed-again@0c86ca3`

## Plan

- [x] 1. Per-case timing in `tests/run.sh` (`TESTS_TIMES`), phase split (AC2).
- [x] 2. Profile (AC1): full run with per-case times; `harness-check.sh` and
  shellcheck alone; a full run traced with `$EPOCHREALTIME`/`$BASHPID` in
  `PS4` (scratch copy only) to count processes by source line.
- [x] 3. Cuts in the suite and the hook (AC3): fixture templates,
  `has_out`, message-trace table, slow-first launch order, fewer forks in
  `add_files`/`mk_wp`/`mk_scan_packet`, shellcheck alongside the suite.
- [x] 4. Proof (AC4): full rung green, `has_out` vs `grep -qF` table, a
  seeded failing expectation, a seeded shellcheck finding.
- [x] 5. A/B (AC5): base `0c86ca3` clone and this branch, `validate.sh quick`
  at the same time, two rounds, order swapped.
- [ ] 6. Evidence, TEST_MATRIX row, `human_review`.

## Acceptance Criteria

- [x] AC1 profile recorded before optimizing
- [x] AC2 `TESTS_TIMES` prints phases and slowest cases; output unchanged without it
- [x] AC3 fewer processes at the profiled hot spots
- [x] AC4 proof unchanged
- [x] AC5 A/B measured; target statement

## Validation

- [x] `bash scripts/validate.sh quick` (shellcheck on `PATH`) — rung green
- [x] `bash .harness/quick` with a seeded shellcheck finding — fails
- [x] `has_out` vs `grep -qF` table — identical
- [x] A/B rounds — `real`/`user`/`sys`

## Profile (AC1)

Machine state: 12 logical CPUs at about 94% load from other agents' suites
(about 200 `bash.exe` running); absolute numbers are inflated several times
and only same-time comparisons mean anything.

Full run of `tests/run.sh` at `0c86ca3` plus timing only
(`TESTS_TIMES=300`): real 22m55.8s, user 4m30.0s, sys 18m53.4s, 133 cases.
Sum of case wall times 8507 s (1063 s per job at 8 jobs).

On their own: `harness-check.sh` on this repo real 3.4 s (user 0.8, sys 2.2);
shellcheck over the linted files real 9.7 s (a Windows exe: not in user/sys).

Slowest cases (wall s, 8 in parallel, loaded): install_gitattributes_merge 285,
install_update_current_claude_block 283, trace_check_fails 281,
scout_install_modes 244, story_worktree_remove_checks_first 228,
install_update_keeps_seeds 216, story_worktree_remove_scan_fails 192,
install_update_names_local_edits 190, install_update_names_claude_block 185,
story_worktree_rare_messages 167, story_worktree_remove_links 165,
scout_install_merge 160, story_worktree_remove_hidden_work 156,
install_gitattributes_every_mode 145, harness_check_rare_messages 144.

By group (sum of case wall s / cases): story_worktree 2227/21, other 1688/36,
install_update 1176/8, install other 1137/13, scout_install 552/4,
deviation_scan 334/5, secret_scan 326/9, deviations 322/16, status_gate
276/7, evidence_stale 263/4, scout_enrich 206/10. deviation_scan_* is no
longer the hot spot of US-027/US-030; story_worktree_* (US-031/US-034) is.

Process cost: 20 runs of `/usr/bin/true` cost 1.6 s CPU (80 ms each) and
7.8 s wall; `git --version` 40 ms CPU, 100 ms wall. CPU per run divided by
the process count below gives the same 80 ms: the suite is bound by how many
processes it creates.

Traced full run (scratch copy, every bash traced with `PS4` holding
`$EPOCHREALTIME $BASHPID`): about 13.5k external commands plus 4.5k bash
forks that exec nothing (function substitutions) — about 18k processes.
External commands by source: `tests/run.sh` 4131, `install-harness.sh` 4074,
`harness-check.sh` 2364 (86 runs), `story-worktree.sh` 1864,
`deviation-scan` 444, others under 160 each. By command: git 3144, grep 1657,
cp 1031, awk 932, dirname 804, mkdir 747, cmp 702, tr 577, sort 499, find 415,
mktemp 406, bash 361.

Hottest lines:

| Processes | Where | What |
| --- | --- | --- |
| 703 | install-harness.sh:367 | `cp -p` per manifest file |
| 610 | run.sh:84, :87 | `grep -qF` in `expect_out` / `expect_no_out` |
| 574 | install-harness.sh:356 | `cmp -s` per manifest file |
| 534 | run.sh:45-57 | `mktemp`, `git init`, `git config` per `new_fixture`/`new_repo` (89 each) |
| 503 | run.sh:73 | `bash`/`env` in `run` (the scripts under test) |
| 361 | install-harness.sh:128 | `mkdir` of a missing folder |
| 255 | harness-check.sh:485-487 | `$(budget_or_default …)` subshells |
| 243 | run.sh:1346-1348 | `dirname`, `mkdir`, `git add` per file in `add_files` |
| 210 | run.sh:2039-2040 | `dirname`, `mkdir`, `cat` in `mk_wp` |
| 200 | install-harness.sh:150 | `source_git` subshell |
| 155 | run.sh:504 | `$(printf '\140\140\140')` in `mk_scan_packet` |
| 134 | run.sh `check_messages` | one `grep` per gate message |

## Deviations

None.

## Notes

- 2026-12-24: harness-git-pull: branch was at `c2eaded`; `origin/main`
  moved to `0c86ca3` (tests-only fix); fast-forwarded. HEAD `0c86ca3`. A/B
  base is a `git clone --shared` of `0c86ca3` in the scratchpad.
- 2026-12-24: A/B round 1 (both green): base 15m44.3s u4m15.6s s17m40.9s;
  branch 15m10.6s u3m59.8s s16m32.6s. An earlier round 1 was stopped: it
  ran `tests/run.sh` from the worktree while I edited it, and bash reads a
  script as it runs; later rounds run from a clone of the commit.
- 2026-12-24: round 2 void: the machine's non-paged pool reached 4.8 GB,
  `git.exe` fails with 0xC000009A (insufficient resources), both runs
  failed 7 cases; afterwards every `git` call exits 127.
- 2026-12-24: the orchestrator reports a kernel handle leak (8.4M handles)
  that needs a reboot. Every measurement in this workpad and the packet's
  Evidence was taken while the leak grew, so the absolute numbers, the
  ~80 ms per process, and maybe the A/B ratio are skewed. The process
  counts come from traces, not timing, so they still hold.
- State: `ea1207a` and `847c474` are committed. The packet's Harness Delta
  and Evidence, this workpad, and the `docs/TEST_MATRIX.md` row are edited
  but not committed (git cannot run). No background runs are left.
- Next steps after the reboot:
  1. Commit the docs edits.
  2. Rerun the A/B: two rounds, order swapped, from clones of `0c86ca3` and
     the branch, on an idle machine if possible. Replace the AC5 table and
     the target statement with the new numbers.
  3. Run `bash scripts/validate.sh quick` with shellcheck on `PATH`.
  4. Set Status `human_review` and commit.

## Confusions

- None so far.
