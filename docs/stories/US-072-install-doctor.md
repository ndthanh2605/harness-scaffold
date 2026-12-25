# US-072 A Read-Only Doctor for a Broken or Stale Install

## Status

human_review

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

`scripts/harness-doctor.sh` answers "is this install healthy?" in one place. It is
read-only, shipped by the installer, run on demand (not by any rung), and prints one
`problem: <what is wrong> — <what to do>` line per finding. Exit 0 when nothing is
found, 1 when something is, 2 when it could not run. It does not repeat the checks
of `scripts/harness-check.sh`; managed-file drift is the installer's own
`--update --dry-run` logic, run from the harness clone given with `--source`.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "No Doctor Command for a Broken or Stale Install"
- `docs/ROADMAP.md` → Phase 13
- `docs/stories/US-028-installer-update-mode.md`, `docs/stories/US-040-update-names-local-edits.md` (the drift logic reused)
- `docs/stories/US-057-every-script-ships.md` (a new script must be in the manifest)

## Acceptance Criteria

- AC1: A `.harness/<rung>` hook that exists but is not executable, or has CRLF line
  endings, is a problem with its fix; so is a rung that an unfinished story packet
  names as proof (`validate.sh <rung>` in `## Validation`) with no hook. A done
  story's rung is not checked.
- AC2: A workpad with no story packet (`<ID>-<slug>.workpad.md` without
  `<ID>-<slug>.md`, `<dir>/workpad.md` without `<dir>/execplan.md`, at the root and in
  epic folders) is a problem.
- AC3: A repository path in backticks in a shipped skill (or a `references/` path of
  the skill's own folder) that does not exist is a problem. Placeholders, opt-in
  rung hooks (a `.example` exists) and the optional scout files are not.
- AC4: With `--source <harness clone>`, the installer of that clone runs as
  `--update --dry-run` and each managed file it would create, update or merge, and
  each retired file, is a problem; a file the installer names as edited by the project
  is reported once, as edited. Without `--source` a `note:` says drift was not checked.
- AC5: Read-only: no file of the repository changes. Exit 0/1/2 as in the contract;
  wrong usage, no `docs/HARNESS.md`, or a failed installer run exit 2.
- AC6: The script is in the install manifest and the `.gitattributes` LF block,
  tracked with its exec bit, and documented in `scripts/README.md`,
  `docs/ADOPTION.md` and `docs/HARNESS.md`; `tests/run.sh` has cases for AC1–AC5;
  `docs/TEST_MATRIX.md` has a row.

## Design Notes

- Decision (new script vs `install-harness.sh --check` vs `harness-check.sh`): a new
  shipped script, reasons in the workpad Notes.
- Forks: one awk over the packets, one over the skills, the rest bash builtins.
- The exec bit of a hook git tracks stays `harness-check.sh`'s check; the doctor reads
  the working tree mode (what `validate.sh` tests with `[ -x ]`).

## Invariants & Flex

- `[INVARIANT]` The doctor writes nothing in the repository.
- `[INVARIANT]` `install-harness.sh` changes only by one manifest line; its update
  logic is called, not copied.
- `[INVARIANT]` No gate, rung or existing check changes what it accepts.
- `[FLEX]` Message wording, the set of extra checks, case names.

## Declared Files

```files
docs/stories/US-072-install-doctor.md
docs/stories/US-072-install-doctor.workpad.md
scripts/harness-doctor.sh
scripts/install-harness.sh
scripts/README.md
.gitattributes
docs/ADOPTION.md
docs/HARNESS.md
tests/run.sh
docs/TEST_MATRIX.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | `TESTS_ONLY="doctor_clean_install doctor_lists_problems doctor_cannot_run doctor_drift_from_source" bash tests/run.sh` |
| Integration | `harness-check` green (the new script ships: manifest check) |
| E2E | — |
| Platform | Windows (Git Bash); CI on Linux runs the quick rung |
| Release | `bash scripts/validate.sh quick` (deferred to the orchestrator's final pass) |
| Model/Property | — |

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

New shipped script `scripts/harness-doctor.sh`; documented where the other scripts are.

## Workpad

Execution state lives in `docs/stories/US-072-install-doctor.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

2026-12-25, Windows (Git Bash). Not run in this session: the human's go-ahead puts
all verification (the four cases above, shellcheck, harness-check, the quick rung) in
one final orchestrator pass, while another session is timing runs on this machine.
Written, not yet run: `doctor_clean_install`, `doctor_lists_problems`,
`doctor_cannot_run`, `doctor_drift_from_source`. Matrix row US-072.
