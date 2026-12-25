# US-086 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-086-doctor-relative-source.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-086@d20a1ab`

## Plan

- [x] Add a relative `--source` sub-run to `doctor_drift_from_source`; show it red.
- [x] Move the `--source` `-d` test and resolution above the root lookup.
- [x] Note in `--help` that a relative `<dir>` is read from the current folder.

## Acceptance Criteria

- [x] AC1: relative `--source` from a subfolder compares (exit 1).
- [x] AC2: refusals keep messages and exit 2; root lookup CDPATH-safe.

## Validation

- [x] `TESTS_ONLY="doctor_clean_install doctor_lists_problems doctor_cannot_run doctor_drift_from_source doctor_in_terminal cdpath_root_lookup" bash tests/run.sh` — 5 passed, 1 n/a (no util-linux script)
- [x] red-before: same case with the old doctor — "expected exit 1, got 2 … --source '../../fx.18060' is not a directory"
- [x] shellcheck 0.12.0 on `scripts/harness-doctor.sh tests/run.sh` — clean
- [x] `bash tests/script-conventions.sh`, `bash scripts/harness-check.sh` — pass
- [ ] full `validate.sh quick` — not run here (this machine leaks handles on the full Git Bash suite; left to the orchestrator's final pass)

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

- 2026-12-25: decisions (made without asking, as instructed):
  - Only the `-d` test and the `cd -- … && pwd` resolution moved above the root
    lookup; the `install-harness.sh` check stays after the install check. So
    with no install and a bad `--source`, the `--source` message now comes first;
    both exit 2, no message text changed.
  - The sub-run sits in `doctor_drift_from_source` (the doctor's `--source`
    compare case), before the `rm validate.sh` sub-run; it uses
    `../../<fixture name>` from `$T/docs`, which from the root would name
    `$WORK/../<fixture>`, a folder the case asserts does not exist.
  - `--help` gains "a relative <dir> is read from the current folder".

## Confusions

<!-- only include when something was genuinely unclear during execution -->
- Close-out 2026-12-25, decided by the orchestrator: status `done`. orchestrator's Git Bash `validate.sh quick` on 1affe80 (2026-12-25): exit 0, 394 s wall (baseline 450 s, −12%), 172 passed / 4 n/a, System handles +35,499.
