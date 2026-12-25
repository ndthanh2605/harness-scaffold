# US-073 Doctor Asks the Install Question in a Terminal

## Status

human_review

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None.

## Product Contract

`scripts/harness-doctor.sh --source <clone>` checks an install for drift by running
`install-harness.sh --directory <root> --update --dry-run`. That call has no
`--yes`, so when the doctor runs in a terminal the installer asks "Install Harness v0
into [<root>]:" on `/dev/tty` and waits for an answer the doctor never mentions.
CI and the Windows dev machine run without a terminal, so no case saw it; the full
suite run from `wsl.exe` (which gives a terminal) hung on it (2026-12-25). After this
story the doctor never asks: in a terminal or without one it gives the same output
and exit code.

## Relevant Product Docs

- `docs/stories/US-072-harness-doctor.md` (the doctor's contract)

## Acceptance Criteria

- AC1: `harness-doctor.sh` passes `--yes` to its `--update --dry-run` installer call,
  so the installer never prompts from it.
- AC2: a new `tests/run.sh` case runs `harness-doctor.sh --source` inside a
  pseudo-terminal (`script` from util-linux, bounded by `timeout`) and fails if the
  install question appears, if the run times out, or if the drift problems the
  existing case expects are missing. Where `script` is missing (Git Bash) the case
  is not applicable; Linux CI and WSL run it.
- AC3: the new case fails on the code before the fix (shown once, recorded in the
  workpad) and passes after it; the full suite passes in WSL and on Git Bash.

## Design Notes

- With `--dry-run`, `--yes` only skips the target prompt: without a terminal the
  installer already took that path, so the doctor's output without a terminal does
  not change.

## Invariants & Flex

- `[INVARIANT]` The doctor's output and exit codes without a terminal stay as they
  are (the existing `case_doctor_*` cases unchanged).
- `[INVARIANT]` The installer is not changed.
- `[FLEX]` How the case builds its pseudo-terminal command and its timeout value.

## Declared Files

```files
scripts/harness-doctor.sh
tests/run.sh
docs/stories/US-073-doctor-prompts-on-terminal.md
docs/stories/US-073-doctor-prompts-on-terminal.workpad.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | new `tests/run.sh` case in a pseudo-terminal: red before the fix, green after; existing doctor cases unchanged |
| E2E | full `tests/run.sh` in WSL (`setsid` not needed any more for this case) and `bash scripts/validate.sh quick` on Git Bash |
| Platform | Linux (WSL, then CI after the push) and Git Bash (case not applicable) |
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

- Made: `harness-doctor.sh --source` no longer asks the installer's target question
  in a terminal; a pseudo-terminal case guards it on Linux.
- Learned: CI and the Windows dev machine run without a terminal, so prompts under
  `/dev/tty` go untested; a WSL run from `wsl.exe` has one and found this.
- Proposed: none.

## Workpad

Execution state lives in `docs/stories/US-073-doctor-prompts-on-terminal.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Commits: `72eb10c` (case), `c51fd3e` (fix), `99e0e44` (case in ALL_CASES),
  `9ebaeb0` (SC2337 fix, workpad).
- AC1: `scripts/harness-doctor.sh` drift call now ends `--update --dry-run --yes`.
- AC2: `case_doctor_in_terminal` runs `timeout 60 script -qec "<doctor --source>"`,
  expects exit 1, no "Install Harness v0 into", and the HARNESS.md drift problem;
  not applicable without util-linux `script` (Git Bash).
- AC3, WSL Debian on a clone of the branch at `99e0e44`: with the old doctor restored,
  `tests/run.sh: 1 of 1 case(s) failed.` (output began "Install Harness v0 into
  [...]:"); after the fix, full suite with a terminal and under `setsid -w`:
  `146 case(s) passed, 12 not applicable here.`, `ok: doctor_in_terminal`, real
  16.1s. At `67e250b` the same run with a terminal hung over 10 minutes.
- Git Bash `bash scripts/validate.sh quick` on `99e0e44`: 156 passed, 2 n/a
  (`doctor_in_terminal`, the mount-point case); red only on SC2337 in the new case,
  fixed in `9ebaeb0`.
- Git Bash `bash scripts/validate.sh quick` on `9ebaeb0`: `tests/run.sh: 156 case(s)
  passed, 2 not applicable here.`, `=== validate:quick passed with 2 skipped
  check(s) ===`, real 8m39.1s.
- Supervise (fresh agent) at `0a0010a`, in WSL: red on the old doctor, all 5 doctor
  cases green, full suite 146 passed, 12 n/a with and without a pseudo-terminal; with
  stdin held open the old doctor hung (timeout 124) and the new one finished
  (`harness-doctor: no problems found.`). No defects. Linux CI runs after the push.
Add commands, reports, screenshots, or links after validation exists.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-073-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
