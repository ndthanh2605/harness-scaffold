# US-063 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-063-fewer-processes-shipped-scripts.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-063-fewer-processes-shipped-scripts@eefc782`

## Plan

- [x] 1. Profile at the base (AC1): traced full run, counts per script and line.
- [ ] 2. `install-harness.sh` (AC2): batched hash compare in update mode, batched
  `tar` copy of created files, builtins for path and date handling.
- [ ] 3. `story-worktree.sh` (AC3): preamble, one `git worktree list` read.
- [ ] 4. `harness-check.sh` (AC4): `ROOT`, budgets, file lists.
- [ ] 5. Differential proof per script (AC5), targeted `TESTS_ONLY` runs.
- [ ] 6. Traced profile on the branch (AC6).
- [ ] 7. A/B after a reboot, without and with the Defender exclusion (AC7).
- [ ] 8. Evidence, TEST_MATRIX row, ROADMAP, backlog, `human_review`.

## Acceptance Criteria

- [x] AC1 profile at the base
- [ ] AC2 installer cuts
- [ ] AC3 story-worktree cuts
- [ ] AC4 harness-check cuts
- [ ] AC5 differential proof, suite green
- [ ] AC6 at least 30% fewer external commands
- [ ] AC7 A/B, 2m00s statement

## Validation

- [ ] `bash scripts/validate.sh quick` — rung green, message trace clean
- [ ] differential scenarios, base vs branch — same stdout, stderr, exit, tree
- [ ] traced full run — external commands per script

## Profile (AC1)

Base `63287d1` (the shipped scripts are the same at `eefc782`), 2026-12-25, idle
machine apart from this run, 12 CPUs, `TESTS_JOBS` 8. Method: the full run's own
message trace (`BASH_ENV`, US-043) kept in a scratch folder (one-line patch of a
scratch clone: `TRACE="${PROF_TRACE_DIR:-$WORK/trace}"`), then every traced
command word that is not a builtin, keyword or function of the scripts counted
per `file:line`. Forks without an exec (`$( )` of builtins) are not counted.

`TESTS_TIMES=30 bash tests/run.sh`: all 146 passed; real 7m48.3s, user 4m12.9s,
sys 14m23.3s; wall ms: setup 1976, cases 413013 (8 in parallel), message trace
3429. Slowest: install_update_current_claude_block 109 s, scout_install_modes
105 s, scout_install_merge 100 s, install_gitattributes_merge 78 s,
story_worktree_blocked_by_format 73 s. CPU 18.6 min over 6.9 min of cases: about
2.7 CPUs busy, so each process is slow, not the CPUs few.

External commands of the shipped scripts: 11,050 in total.

| Script | Commands |
| --- | --- |
| install-harness.sh | 4,201 |
| story-worktree.sh | 3,183 |
| harness-check.sh | 2,918 |
| deviation-scan | 444 |
| new-story.sh | 157 |
| validate.sh | 147 |

By command: git 3,243, awk 1,107, grep 1,003, cp 820, dirname 632, cmp 630,
sort 551, mkdir 466, find 447, tr 439, sed 282, wc 240, curl 156, mktemp 141,
basename 130, date 130.

Hottest lines:

| Commands | Where | What |
| --- | --- | --- |
| 718 | install-harness.sh:367 | `cp -p` per created file (`write_source_file`) |
| 583 | install-harness.sh:356 | `cmp -s` per file (`same_ignoring_cr`) |
| 377 | install-harness.sh:128 | `mkdir -p` of a missing folder (`make_parent`) |
| 200 | install-harness.sh:150 | `source_git` (history) |
| 154 each | story-worktree.sh:56, 57, 60 (git, sed), 67 | preamble: toplevel, `dirname`, first `worktree list`, `remote get-url` |
| 142–148 | story-worktree.sh:74, 77, 83, 88, 91, 117 | `main_ref`, `resolve_main`, `find_worktree` |
| 154 | harness-check.sh:298 | awk over packets (one per run, needed) |
| 133, 131, 130, 130 | install-harness.sh:942, 118, 120, 968 | `dirname`, `dirname`, `basename`, `date` once per install |
| 99 each | harness-check.sh:15, 30, 35, 39 (find, sort), 555, 554, 576 (find, sort) | fixed per run |
| 94 | install-harness.sh:357 | `tr` (CR fallback) |

Handle cost (measured by the `multi-harness` session, 2026-12-25, System PID 4
`HandleCount`): a Git Bash external command about 2.2 handles and 147 ms; a `$( )`
fork about 1.2 and 49 ms; a builtin about 0. One full quick gate about 80k.

## Deviations

None.

## Notes

- 2026-12-25: intake settled with the human: scope the three shipped scripts only;
  `tar` allowed for created files; AC7 bar 2m00s, measured with a Defender
  exclusion the human sets; a shortfall is recorded and a follow-up opened. The
  ROADMAP ID US-063 is kept (the `multi-harness` session holds US-068).
- 2026-12-25: packet pushed as `eefc782` (quick gate 146/146, real 9m27s with a
  second suite running). `story-worktree.sh start US-063` made this worktree
  from `origin/main` `eefc782`; it is current, so `harness-git-pull` has nothing
  to rebase. Status `todo → in_progress`.
- 2026-12-25: `/tmp` (msys) holds about 33k entries, but it is the Windows
  `%TEMP%`, shared with Chrome and other tools; `tests/run.sh` removes `$WORK` on
  exit, so only killed runs leave folders. Not in scope.
- The machine is near its handle limit (about 1.89M System handles, WSL refuses
  to start): AC7 waits for a reboot. Iterate with `TESTS_ONLY`.

## Confusions

- None so far.
