# US-092 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-092-suite-fixtures-from-templates.md. -->

**Environment:** `windows:F:/Projects/harness-scaffold.worktrees/US-092@7ff91fe` (rebased on main 176ec85, US-091); verification in WSL Debian (bash 5.2.37)

## Plan

- [x] 1 Profile `tests/run.sh` on e0bee24 (WSL strace, attributed: scratchpad `u92/prof.sh`, prof `analyze.py`)
- [x] 2 Message trace: restricted grep, builtin formatting, bash definition filter
- [x] 3 `trace_check_fails`: one-process probe case in both nested runs
- [x] 4 Setup: no packet copy-then-delete, `$BASE` as fixture template, lazy base templates for one-case runs, no `( cd )`/`$(cd && pwd)`/procsubst/pipe of four
- [x] 5 Fixtures: scan and evidence templates; global git config file (receive-pack maintenance); `wt()` without `env -C`; small helper cuts

## Acceptance Criteria

- [x] AC1 Full `bash tests/run.sh` in WSL, strace, same base (main 176ec85 vs this branch): process creations 9,608 -> 8,950 (-658), successful execs 8,790 -> 8,352 (-438), `git maintenance` launches 19 -> 0. Attribution from the profile of e0bee24 (tests/run.sh's own sites, 4,068 creations): `trace_check_fails` 638 (of which ~510 were `$(sed | cut)` per unprinted message in its traced nested run), push maintenance 2 per push, setup ~19, `wt` one extra exec per call (159)
- [x] AC2 No assertion removed. Message trace: byte-identical output old vs new on a traced two-case run (166 unprinted messages, scratchpad `u92/eq2.sh`), identical fired-key set on a saved full-run trace (181 keys, `u92/eq.sh`). `trace_check_fails` keeps every expectation; only the case the nested runs select changed (`trace_probe`, added to the copy by the existing sed)
- [x] AC3 Every fixture is still a fresh `cp -R` copy; `$BASE` is read only (the one case that copied all of it now also removes the copied `.git`)
- [x] AC4 Full suite green in WSL; shellcheck, conventions, harness-check clean on Git Bash

## Validation

- [x] `bash tests/run.sh` in WSL on this branch: 167 passed, 12 not applicable (also inside the strace count, rc 0); message trace phase 6,882 ms (incl. a 2.9 s probe of mine; ~4 s plain) -> 469-488 ms in WSL; the old `cat | grep | sed | sort -u` took 4.85 s on the saved trace, the new grep 0.37-0.51 s
- [x] `TESTS_ONLY="trace_check_fails harness_check_skill_frontmatter harness_check_hook_precommit"` in WSL: passed
- [x] Git Bash: `shellcheck tests/run.sh` clean; `bash tests/script-conventions.sh` ok; `bash scripts/harness-check.sh` passed (92 packets)
- [x] Git Bash check of the global config: `GIT_TRACE=1 git push` to a local bare repo shows 3 maintenance lines without it, 0 with it; `git config --show-origin user.name` still reads the user's own `~/.gitconfig` through the include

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

- 2026-12-26: decided by the orchestrator's delegate (no question to the human):
  - The nested runs of `trace_check_fails` run a case added to the copy (`trace_probe`: `new-story.sh US960 demo` from `$BASE`, refused before any file is read) instead of `new_story_refusals` and `validate_hook_not_executable`: the proof is about the trace check, and the probe prints the listed message the check needs.
  - `$BASE` is the fixture template (with the empty repo's `.git`): one tree copy less per run, three per `trace_check_fails`.
  - Sibling request (US-091, via the coordinator): git drops `GIT_CONFIG_*` for its local transport, so receive-pack started `git maintenance run --auto` on every push. Fixed suite-wide with `GIT_CONFIG_GLOBAL` pointing at a file in `$WORK` that includes the caller's global files (`~` expanded by git from HOME, so a case that changes HOME still sees its own) and sets `maintenance.auto`, `gc.auto`, `receive.autogc`; covers origins made in case bodies too, not only `mk_wt_repo`. The `GIT_CONFIG_*` variables stay for git older than 2.32.
  - Sibling request: `wt()` execs story-worktree.sh after a `cd` in run's `$( )` (`wt_exec`), not through `env -C`.
  - Not done: the `mk_git_shim` `/bin/sh` hop (the shim must see every git call to inject failures; a cheaper wrapper needs a compiled program); fixture pushes replaced by ref writes plus alternates (would change what origin holds).
  - The scan and evidence templates are built by background jobs like US-085's; template builds make their own scan repo so the wt build (which the slowest case waits for) does not wait on another job.


- YYYY-MM-DD: <progress note>

## Confusions

<!-- only include when something was genuinely unclear during execution -->
- Close-out 2026-12-26, decided by the orchestrator: status `done`. Git Bash `validate.sh quick` on a039c5c (orchestrator, 2026-12-26, all three Phase 20 stories landed): exit 0, 226 s wall (269 s after Phase 19, 394 s before it), 175 passed / 4 n/a, System handles +17,876.
