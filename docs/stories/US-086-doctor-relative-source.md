# US-086 Doctor Reads a Relative `--source` From the Caller's Folder

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

tiny

## Blocked By

None.

## Product Contract

`scripts/harness-doctor.sh --source <dir>` reads a relative `<dir>` from the
folder the command was run in, not from the repository root: it resolves
`--source` to an absolute path (with `CDPATH='' cd --`) before its root lookup
changes folder. The messages and exit codes stay as they were; `--help` says a
relative `<dir>` is read from the current folder.

## Relevant Product Docs

- `docs/ROADMAP.md` → Phase 18
- `docs/HARNESS_BACKLOG.md` → "harness-doctor Resolves a Relative `--source` From
  the Repository Root"

## Acceptance Criteria

- AC1: run from a subfolder of an install, `bash ../scripts/harness-doctor.sh
  --source <relative path>`, where the path resolves only from that subfolder,
  compares the managed files with that harness (exit `1`, names the edited and
  out-of-date files). Proof: case `doctor_drift_from_source` (relative sub-run),
  red before the fix.
- AC2: the other `--source` refusals keep their messages and exit `2`, and the
  root lookup stays CDPATH-safe. Proof: cases `doctor_cannot_run`,
  `cdpath_root_lookup`.

## Design Notes

- Domain rules: the `-d` test and the `cd -- … && pwd` resolution move above the
  root lookup; the `scripts/install-harness.sh` check stays after it, so with an
  absent install and a bad `--source` the `--source` message now comes first
  (both exit `2`).

## Invariants & Flex

Mark load-bearing decisions so an implementer — especially a fast/weak model in
auto-accept — knows what must not change. See `docs/HARNESS.md` →
`### Plan Deviation Protocol`.

- `[INVARIANT]` the `--source` messages and exit codes; the `CDPATH='' cd --`
  form.
- `[FLEX]` where in the script the resolution sits, as long as it precedes the
  root lookup.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

The complete list of files this story may create or modify. Adding a file not
listed here is a deviation when it crosses an `[INVARIANT]` — log it in the
workpad `## Deviations`. In a harness-only repo this lists the docs, skills, and
templates the story touches; once a project adds implementation it also lists the
product source paths. One path per line inside the fence.

```files
scripts/harness-doctor.sh
tests/run.sh
docs/TEST_MATRIX.md
docs/stories/US-086-doctor-relative-source.md
docs/stories/US-086-doctor-relative-source.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a (shell scripts) |
| Integration | `tests/run.sh` cases `doctor_drift_from_source`, `doctor_cannot_run`, `cdpath_root_lookup`; `scripts/validate.sh quick` |
| E2E | n/a |
| Platform | n/a |
| Release | n/a |
| Model/Property | n/a |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- A planned interface, signature, dependency, or data model does not work as
  specified and must change.
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.
- The only way to make something pass is a workaround, `TODO`/`FIXME`/`HACK`,
  or a suppressed warning / type error.
- An architecture constraint must be bent.

## Harness Delta

None.

## Workpad

Execution state lives in `docs/stories/US-086-doctor-relative-source.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Red-before (Windows Git Bash, 2026-12-25): with the old
  `scripts/harness-doctor.sh` stashed back, `TESTS_ONLY=doctor_drift_from_source`
  failed: "expected exit 1, got 2; output: harness-doctor.sh: --source
  '../../fx.18060' is not a directory".
- Green (same machine): `TESTS_ONLY="doctor_clean_install doctor_lists_problems
  doctor_cannot_run doctor_drift_from_source doctor_in_terminal
  cdpath_root_lookup"`: 5 passed, 1 n/a (`doctor_in_terminal`: no util-linux
  script). shellcheck 0.12.0 clean on both files; `tests/script-conventions.sh`
  and `scripts/harness-check.sh` pass. The full suite was not run here (targeted
  run only, by the orchestrator's instruction).
- Final pass: orchestrator's Git Bash `validate.sh quick` on 1affe80 (2026-12-25): exit 0, 394 s wall (baseline 450 s, −12%), 172 passed / 4 n/a, System handles +35,499.
