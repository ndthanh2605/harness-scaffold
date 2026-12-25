# US-073 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-073-doctor-prompts-on-terminal.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-073-doctor-prompts-on-terminal@99e0e44`; WSL Debian (bash 5.2, util-linux 2.41) on a clone of the branch

## Plan

- [x] 1. Add `case_doctor_in_terminal` and show it fails on the old doctor (`72eb10c`, `99e0e44`).
- [x] 2. Pass `--yes` in the doctor's installer call (`c51fd3e`).
- [x] 3. Full suite in WSL with and without a terminal; quick gate on Git Bash.

## Acceptance Criteria

- [x] AC1 `--yes` on the doctor's `--update --dry-run` call
- [x] AC2 pseudo-terminal case, not applicable without util-linux `script`
- [x] AC3 red before, green after; full suite in WSL and on Git Bash

## Validation

- [x] WSL: `TESTS_ONLY=doctor_in_terminal bash tests/run.sh` with the old doctor
  restored — `tests/run.sh: 1 of 1 case(s) failed.` (the install question in the output)
- [x] WSL, with a terminal: `bash tests/run.sh` — `146 case(s) passed, 12 not
  applicable here.`, `ok: doctor_in_terminal`, real 16.1s (the same run hung at
  `67e250b` before this story)
- [x] WSL, without a terminal (`setsid -w`): same result
- [x] Git Bash: `bash scripts/validate.sh quick` on `9ebaeb0` — rung green (156 passed, 2 n/a: the new case and the mount-point case); on `99e0e44` it was red only on SC2337 in the new case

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

- 2026-12-25: found while running the full suite from `wsl.exe` at `67e250b`: the
  run hung for over 10 minutes; `/proc` showed the installer under
  `harness-doctor.sh` reading `/dev/tty` at the target prompt
  (`install-harness.sh:1035`). Without a terminal (`setsid -w`) the same suite passed.
- 2026-12-25: supervise found no defect; the human approved landing ("duyet").
  `human_review → merging → done`; main fast-forwarded and pushed.
- The pseudo-terminal of `script` gets EOF on stdin from `/dev/null`, so the old code
  printed the question and went on with the default instead of hanging; the case
  checks the question, and `timeout 60` bounds a hang.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
