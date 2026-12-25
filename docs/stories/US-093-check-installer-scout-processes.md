# US-093 Check Installer Scout Processes

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (shipped scripts and suite case bodies; behaviour-preserving refactor)

## Blocked By

None.

## Product Contract

`scripts/install-harness.sh` and `scripts/scout-hook.sh` print the same messages,
in the same order, with the same exit codes and write the same files, while
starting fewer processes, above all fewer Python interpreters (each start costs
100-200 ms on Windows). The scout and install cases of `tests/run.sh` keep every
assertion while their bodies start fewer processes, so the Git Bash quick rung
moves toward the 2m00s target the human kept (`docs/ROADMAP.md` → Phase 20).
`scripts/harness-check.sh`, `scripts/validate.sh`, `scripts/scout-enrich.py` and
the evidence, status-gate and citation cases were profiled too; the workpad says
why they were left as they are.

## Relevant Product Docs

- `docs/ROADMAP.md` → Phase 20
- `docs/HARNESS.md` → `## Validation Ladder`
- `scripts/README.md` → `## Shell Conventions`

## Acceptance Criteria

- AC1: `install-harness.sh --with-scout` starts Python twice instead of five
  times: one program finds the interpreter and reads `.claude/settings.json`
  (the merged text is kept and written by bash; `register_scout` reuses the
  result instead of checking again), plus the `--status` run. The messages for
  no Python, an old Python, a link, an unwritable `.claude` and an unmergeable
  file keep their order.
- AC2: a local `--update` reads the source history with one `git log` (no awk
  and sort), `retired_files` sorts in its awk and loops in the installer's own
  shell, and `was_shipped` takes the blob of a target file without CRs from the
  `hash-object` that `load_same_as_source` already ran.
- AC3: `scout-hook.sh` starts each interpreter in a single process (exec and a
  here-string instead of a pipe in `$( )`).
- AC4: case bodies (`scout_hook_wrapper`, `scout_install_merge`,
  `scout_install_refusals`, `scout_install_modes`, `scout_registered_command`,
  `scout_python_isolated`, `install_gitattributes_merge`) start fewer processes
  with every assertion kept (where each one went is listed in the workpad).
- AC5: process creations of the target cases drop, measured with strace in WSL
  against `main` (per-case numbers and Python launches in the workpad).
- AC6: no proof dropped: the full suite passes in WSL, the scout and history
  cases pass on Git Bash, and old and new installers give byte-identical output
  and trees on real-history and synthetic retired-file fixtures.

## Invariants & Flex

- `[INVARIANT]` Output text, its order, exit codes and files written by the
  installer and the hook.
- `[INVARIANT]` bash 3.2 for `install-harness.sh` and `scout-hook.sh`; awk in
  the common subset of gawk, mawk and BSD awk.
- `[INVARIANT]` Shared helpers and fixture builders of `tests/run.sh` belong to
  US-092; requests go to the workpad.
- `[FLEX]` How facts are gathered (one Python program, REPLY functions, globs).

## Declared Files

```files
scripts/install-harness.sh
scripts/scout-hook.sh
tests/run.sh
docs/stories/US-093-check-installer-scout-processes.md
docs/stories/US-093-check-installer-scout-processes.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | Existing `tests/run.sh` scout_* and install_* cases |
| Integration | Old-vs-new installer output and tree comparison in WSL (real history, synthetic retired files) |
| E2E | Full `bash tests/run.sh` in WSL; scout and history cases on Git Bash; `bash scripts/harness-check.sh` |
| Platform | strace process and Python-launch count per case in WSL, before and after |
| Release | n/a |
| Model/Property | n/a |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) when an output,
its order or an exit code would change, or an assertion would have to be dropped.

## Harness Delta

None.

## Workpad

Execution state lives in `docs/stories/US-093-check-installer-scout-processes.workpad.md`.

## Evidence

WSL strace, 65 target cases: 3,357 -> 2,980 process creations without the driver, Python execs 223 -> 135 (workpad). Git Bash `validate.sh quick` on a039c5c (orchestrator, 2026-12-26, all three Phase 20 stories landed): exit 0, 226 s wall (269 s after Phase 19, 394 s before it), 175 passed / 4 n/a, System handles +17,876.
