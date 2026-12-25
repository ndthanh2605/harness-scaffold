# US-089 Harness Check Fewer Processes

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (shipped scripts; behaviour-preserving refactor)

## Product Contract

`scripts/harness-check.sh`, `scripts/validate.sh`, `.harness/deviation-scan.example`
and `scripts/deviations.sh` report the same messages, in the same order, with the
same exit codes and the same files read, while starting fewer processes, so the
quick gate moves toward the 2m00s target the human kept on 2026-12-25
(`docs/ROADMAP.md` → Phase 19). No check is dropped or weakened.

## Relevant Product Docs

- `docs/ROADMAP.md` → Phase 19
- `docs/HARNESS.md` → `## Validation Ladder`, Exit codes
- `scripts/README.md` → `## Shell Conventions` (one awk or grep over many files)

## Acceptance Criteria

- AC1: `harness-check.sh` reads the backlog, archive, ROADMAP, HARNESS.md,
  installer, ADOPTION.md and CLAUDE.md budget facts in the same awk that scans the
  packets (one process instead of about ten awk, grep, sort, wc and find passes);
  the shipped-skill list comes from a bash glob; the CLAUDE.md block joins the
  two citation greps of the shipped sources (five greps become three) and grep
  exit 2 still sets `cite_unrun`; git calls run as `$(exec git ... 2>/dev/null)`.
- AC2: `validate.sh` `run_hook` decides the `skip` opt-out with parameter
  expansion (no tr, grep, sed), runs grep for `skip:`/`n/a:` lines only when the
  output may hold one, and starts harness-check with `exec`.
- AC3: the deviation scan reads the commits with one `git diff --name-status`
  (both the changed and the added view), filters every candidate path with one
  sort and grep pipeline, reads the Declared Files of all packet files with one
  awk, and saves the forks of `$( )` with `exec`; `deviations.sh` execs its awk.
- AC4: process creations of the whole quick rung drop, measured with strace in
  WSL against `main` (numbers in the workpad).
- AC5: no proof dropped: the full suite passes in WSL, and old and new scripts
  give byte-identical output on extra fixtures (edge cases listed in the
  workpad); any difference is named in the workpad. A new case,
  `deviation_scan_index_and_base`, covers the scan paths that had none (a
  staged-only new file, a marker reverted in the work tree, a base equal to
  HEAD) and passes with the old and the new scan.

## Invariants & Flex

- `[INVARIANT]` Output text, its order, and exit codes of the four scripts.
- `[INVARIANT]` bash 3.2 for `validate.sh` and the deviation scan; awk in the
  common subset of gawk, mawk and BSD awk.
- `[FLEX]` How the facts are gathered (one awk, globs, REPLY functions).

## Declared Files

```files
scripts/harness-check.sh
scripts/validate.sh
.harness/deviation-scan.example
scripts/deviations.sh
tests/run.sh
docs/TEST_MATRIX.md
docs/stories/US-089-harness-check-fewer-processes.md
docs/stories/US-089-harness-check-fewer-processes.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | Existing `tests/run.sh` cases for each rewritten path (harness-check rules, validate hooks, deviation scan, deviations.sh) |
| Integration | Old-vs-new output comparison on extra fixtures in WSL (mawk and gawk) |
| E2E | Full `bash tests/run.sh` in WSL; `bash scripts/harness-check.sh` on Git Bash |
| Platform | strace process count of `validate.sh quick` in WSL, before and after |
| Release | n/a |
| Model/Property | n/a |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) when an output,
its order or an exit code would change, or a check would have to be dropped.

## Harness Delta

None.

## Workpad

Execution state lives in `docs/stories/US-089-harness-check-fewer-processes.workpad.md`.

## Evidence

Git Bash `validate.sh quick` on eb0bd18 (orchestrator, 2026-12-26, all four Phase 19 stories landed): exit 0, 269 s wall (394 s before), 175 passed / 4 n/a. WSL results are in the workpad.
