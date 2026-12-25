# US-085 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-085-quick-gate-test-cuts.md. -->

**Environment:** `win10-gitbash+wsl-debian:F:/Projects/harness-scaffold.worktrees/US-085@d20a1ab`

## Plan

- [x] 1 Profile: per-case process counts in WSL (serial run, PID deltas) and Git
  Bash timings of the heaviest cases and of the fixture builders.
- [x] 2 Templates for `mk_wt_repo`, `mk_started_repo`, `mk_update_repos` and a
  pre-installed slim target (`mk_installed_repo`, scout install cases).
- [x] 3 Cheaper duplicates without dropping a proof (table below).
- [x] 4 WSL before/after; Git Bash `TESTS_ONLY` checks of the touched Windows
  cases; shellcheck; packet, matrix row.

## Acceptance Criteria

- [x] AC1 templates, background build, process-free wait, fallback to an own build
- [x] AC2 each moved proof listed below
- [x] AC3 diff: `tests/run.sh` and docs only
- [x] AC4 WSL green before/after; Git Bash touched cases green; 2m00s gap open (orchestrator measures)
- [x] AC5 shellcheck clean; matrix row

## Validation

- [x] `bash scripts/wsl-gate.sh` — quick rung in WSL: 164 passed, 12 n/a, message trace clean (15.3 s / 15.6 s; before 16.6 s)
- [x] `TESTS_ONLY="scout_install_merge scout_install_modes" bash tests/run.sh` (Git Bash) — both ok
- [x] `TESTS_ONLY="story_worktree_remove_links story_worktree_remove_unreadable_junction story_worktree_remove_volume_junction story_worktree_blocked_by_format" bash tests/run.sh` (Git Bash, plus a throwaway probe case) — all ok; templates used
- [x] shellcheck 0.12.0 `tests/run.sh` — clean
- [ ] Git Bash `bash scripts/validate.sh quick` — the orchestrator's one measurement run

## What moved where (AC2)

| Cut | Before | Now | Where the proof lives |
| --- | --- | --- | --- |
| `mk_wt_repo` template | 17 cases (and every `mk_started_repo`) built the repo, origin and pushes: about 38 processes, 1.7 s on Git Bash | 2 `cp` and a builtin rewrite of `.git/config` | The fixture makes no assertion. Built by the same function once per run; a run of one case builds it in the case |
| `mk_started_repo` template | 15 cases each ran `start US-101` + `expect_rc 0`: about 76 processes, 3.5 s on Git Bash | 3 `cp` and a builtin rewrite of the config, `gitdir` and worktree `.git` files | `start US-101` exits 0: asserted in the template build, once per run. A failing build leaves no template, so each case builds its own and fails on that same `expect_rc` (true only since the backfill fix: until then the `( )` around the start kept `case_fail` from leaving the caller's `$( )`, so the check was dead, as it was before this story). `story_worktree_start` keeps its own start proofs |
| `mk_update_repos` template | 8 cases each ran the v1 install + `expect_rc 0` + "the fixture did not install the version 1 files": about 34 processes, 2.3 s | 2 `cp` (harness history repacked: 1.3 s copy of loose objects before) | Both assertions run in the template build, once per run, same fallback |
| `mk_installed_repo` template | `scout_install_modes` installed the slim harness into 3 new repos (exit code not checked) and committed each | 1 `cp` each | The template build now asserts the install's exit 0 (stricter). The scout installs under test still run in the case |
| `scout_install_merge` | 7 Python runs, one per settings layout | 1 Python run over the 7 (old, merged) pairs; prints `checked 7`, which the case expects, and names each failing layout | Same checks per layout. The layout name is now `os.path.basename`, which reads a Windows path too (`rsplit("/")` did not) |
| `trace_check_fails`, untraced nested run | `TESTS_ONLY=new_story_refusals` (67 processes) | `TESTS_ONLY=validate_hook_not_executable` (8) and `expect_out "ok: …"` | Any case proves "an untraced one-case run passes without a message trace". `new_story_refusals` still runs in the traced nested run and in the full run |
| `scout_install_modes`, modes `""` and `--force` | `git add -A` on an empty repo before `commit --allow-empty` | the commit alone | The add staged nothing |
| Scheduling | `story_worktree_blocked_by_*` started in list order (73 s on Git Bash in US-063) | they start first with the other slow cases | No proof involved |

Not cut, after reading: the `story_worktree_blocked_by_format` scenarios (each
form needs its own packet on origin; joined, one form could hide another), the
`install_gitattributes_merge` layouts (each has its own expected bytes), the
second `--merge --with-scout` run per settings layout (detection of an existing
entry can differ per layout), and a cheaper "push" (origin sharing the objects
by alternates): a push costs about 0.4 s against 0.2 s for add+commit on Git
Bash, so it would save about 2 s of wall time, and alternates need Windows paths
on Git Bash.

## Measurements

- WSL, `scripts/wsl-gate.sh quick`, same command, alternated: before 37.6 s
  (cold WSL start, discarded) and 16.6 s; after 15.3 s and 15.6 s.
- WSL `TESTS_TIMES=300 bash tests/run.sh` on a copy: cases phase 12.9 s → 9.8 s
  (8 jobs); message trace 3.0 s → 2.8 s.
- WSL serial (`TESTS_JOBS=1`), PIDs per full suite run: 23,049 → 21,270
  (−7.7%; Linux PIDs include git's threads, so this is a proxy for Windows
  process starts).
- Git Bash fixture builders, one case alone: `mk_wt_repo` 1.7 s,
  `mk_started_repo` 3.5 s, `mk_update_repos` 2.3 s, copy of the unpacked update
  fixture 1.3 s, `new_fixture` 0.2 s.
- Git Bash subsets are not a usable A/B on this machine: every run leaks handles
  and the next one is slower (a subset of 8 cases took 44.3 s before and 52.1 s
  after, the second run later and with the 4 template builds added to 8 cases).

## 2m00s (hard gate, open)

The orchestrator's Git Bash `validate.sh quick` is the measurement; the baseline
is 450 s (US-068). With about 8% fewer processes, expect roughly 400–420 s:
still about 4m40s over 2m00s. 2m00s would need about 73% fewer process starts
than now, which the test side cannot give without dropping proofs. The target
is not changed here; whether it changes (or what else is cut, such as running
the suite in WSL for the push gate) is for the human to decide.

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

- 2026-12-25: worktree `F:/Projects/harness-scaffold.worktrees/US-085` on
  `story/US-085-quick-gate-test-cuts` from `main` at `d20a1ab`.
- 2026-12-25: decision (orchestrator rule: decide open choices myself) — a run
  that selects one case builds no template (a template would only add the
  copy); any larger selection builds all four even when none of its cases uses
  them, which costs a few dozen processes in the background in a small
  `TESTS_ONLY` run.
- 2026-12-25: decision — the waiting case reads the build's pipe until EOF
  rather than polling (`sleep` is a process per poll on Git Bash).
- 2026-12-25: US-086 (sibling) edits the doctor `--source` cases; this story
  does not touch them. `doctor_drift_from_source` and `doctor_in_terminal` call
  `mk_update_repos` and now get the template copy (same content).
- Close-out 2026-12-25, decided by the orchestrator: status `done`. orchestrator's Git Bash `validate.sh quick` on 1affe80 (2026-12-25): exit 0, 394 s wall (baseline 450 s, −12%), 172 passed / 4 n/a, System handles +35,499.
