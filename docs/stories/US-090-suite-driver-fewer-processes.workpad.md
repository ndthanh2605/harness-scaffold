# US-090 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-090-suite-driver-fewer-processes.md. -->

**Environment:** `Windows Git Bash + WSL Debian:F:/Projects/harness-scaffold.worktrees/US-090@40e22f1`

## Plan

- [x] 1 `run`/`run_stdin` exec programs in their `$( )` (`is_program`: not a function, not a builtin).
- [x] 2 Git auto maintenance and auto gc off via exported `GIT_CONFIG_*` (appended to the caller's).
- [x] 3 Driver: one subshell per case, `wait -n -p` reaping, rc/time in memory, `elapsed_ms`/`slurp` set `REPLY`.
- [x] 4 Fixture and expectation helpers without extra processes.
- [x] 5 Static longest-first `SLOW_FIRST` list from the Git Bash run (gb-j12.log, 40 slowest); jobs default stays 8.

## Acceptance Criteria

- [x] AC1 exec in `run`/`run_stdin`
- [x] AC2 maintenance/gc off; no case tests either (grep: no `maintenance`, `gc`, `config -l` in tests or scripts)
- [x] AC3 driver without bookkeeping forks
- [x] AC4 helpers cheaper
- [x] AC5 longest-first, stale entry exits 2 (checked by mutation), jobs default 8
- [x] AC6 counts below; mutations below
- [x] AC7 green

## Validation

- [x] WSL full `bash tests/run.sh`: 164 passed, 12 n/a (tree-sitter, junctions), exit 0.
- [x] strace in WSL (`strace -f -e trace=execve,clone,clone3,fork,vfork`, full `bash tests/run.sh`, all cases incl. message trace):
  before (main 5a35a2c) 21,472 creations / 15,158 execs; after 18,937 / 14,368:
  -2,535 creations (-11.8%), -790 execs; Cygwin units (forks + execs) 36,630 -> 33,305 (-9%).
- [x] WSL wall, untraced full run: cases 21.0 s -> 12.0 s, message trace 4.9 s -> 3.7 s.
- [x] Mutations (WSL): wrong `expect_open_devs` list, `keep.txt` not "precious"
  (`expect_file`), wrong text attribute (`expect_lf_block`), wrong `expect_rc` all
  FAIL with their messages; a `SLOW_FIRST` entry that is no case exits 2;
  `TESTS_JOBS=x` exits 2.
- [x] shellcheck (Git Bash) clean on `tests/run.sh`; `bash tests/script-conventions.sh` ok;
  `bash scripts/harness-check.sh` ok.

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

- 2026-12-25: decided by the orchestrator's delegate: `wait -n -p` (bash 5.1) for
  the driver rather than a per-case EXIT trap, as four cases set their own EXIT
  trap; the suite now exits 2 with a message on bash < 5.1.
- 2026-12-25: jobs default kept at 8 on the orchestrator's measurement (Git Bash
  TESTS_JOBS=12: 460 s vs 394 s with 8); no core-count default.
- 2026-12-25: `trace_check_fails` nested suites left as they are (each run proves
  something different); they get cheaper through the driver cuts.
- 2026-12-25: `new_fixture`/`new_repo`/`copy_template`/`scout_py` still print
  when called without a variable name, so cases written the old way keep working.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
- Close-out 2026-12-26, decided by the orchestrator: status `done`. orchestrator's Git Bash `validate.sh quick` on eb0bd18 (2026-12-26), after all four Phase 19 stories landed: exit 0, 269 s wall (394 s before Phase 19, -32%), 175 passed / 4 n/a, System handles +21,376.
