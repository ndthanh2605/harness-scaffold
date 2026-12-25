# US-071 A Distinct Exit Code for "Could Not Run"

## Status

human_review

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

The harness checks share one exit-code contract: `0` passed, `1` ran and found
problems, `2` could not run (bad usage, a missing prerequisite, a rung with no hook or
a hook that is not executable), so nothing was checked. `validate.sh` passes a rung
hook's own "could not run" on as `2`, and a finding wins over "could not run" when
both happen in one `quick` run. Exit `1` keeps its meaning, so a caller that tests
only for non-zero is unaffected.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "Checks Use One Exit Code for "Found Problems" and "Could Not Run""
- `docs/HARNESS.md` → `## Validation Ladder`
- `.harness/README.md` → "How it works"
- `docs/ROADMAP.md` → Phase 13

## Acceptance Criteria

- AC1: `scripts/harness-check.sh` exits 2 when it cannot enter the repository root
  (was 1) and still exits 1 on violations; its header states the three codes.
- AC2: `scripts/validate.sh` exits 2 for no rung, an unknown rung, a rung with no
  hook ("not configured") and a hook that is not executable; it exits 2 when a hook
  exits 2, 126 or 127 ("could not run (hook exit N)") and 1 for any other non-zero
  hook code. A hook exiting 127 is no longer reported as "not configured".
- AC3: In `quick`, harness-check exiting 2 prints "harness-check could not run" and
  the rung exits 2; when either part found problems the rung exits 1, even if the
  other could not run.
- AC4: `docs/HARNESS.md` → Validation Ladder and `.harness/README.md` state the
  contract, for the five scripts and for rung hooks; the script headers state it.
  `secret-scan.sh`, `commit-lint.sh` and `deviations.sh` already exit 2 for usage
  errors and need no change.
- AC5: `tests/run.sh` has `case_validate_could_not_run_exit_code` (hook 2, hook 127,
  hook 1, quick hook 2, quick finding + hook 2, quick with harness-check exiting 2),
  the existing validate cases expect 2 where the contract now says so, the message
  trace covers `cannot_run`, and `docs/TEST_MATRIX.md` has a row.

## Design Notes

- `cannot_run` (exit 2) sits beside `fail` (exit 1) in `validate.sh`; `not_run_rc`
  names the codes read as "could not run": 2 by contract, 126/127 from the shell.
- A hook's 2 is trusted as "could not run". A hook whose tool exits 2 for findings
  should map it to 1; callers that test only for non-zero see no change either way.
- Out of scope: the opt-in `--json` output the backlog item also suggests (follow-up,
  not needed until a caller asks for machine-readable findings); SARIF.

## Invariants & Flex

- `[INVARIANT]` Exit 1 still means "found problems" in every script; exit 0 unchanged.
- `[INVARIANT]` No message text a case already checks changes, except the new
  "could not run" wording for hook codes 2, 126 and 127.
- `[FLEX]` Wording, helper names, the precedence rule's phrasing in docs.

## Declared Files

```files
docs/stories/US-071-could-not-run-exit-code.md
docs/stories/US-071-could-not-run-exit-code.workpad.md
scripts/harness-check.sh
scripts/validate.sh
docs/HARNESS.md
.harness/README.md
tests/run.sh
docs/TEST_MATRIX.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | `validate_could_not_run_exit_code` and the updated validate cases |
| Integration | `harness-check` green on this repo's packets |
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

Exit-code contract added to `docs/HARNESS.md` → Validation Ladder. Follow-up (not
filed): an opt-in `--json` output, one record per finding (`rule`, `file`, `line`,
`message`), when a caller needs it.

## Workpad

Execution state lives in `docs/stories/US-071-could-not-run-exit-code.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

2026-12-25, Windows (Git Bash). Nothing was run here (no tests, harness-check or
validate.sh: another session was timing runs on this machine); every check is
deferred to the orchestrator's final pass:
`TESTS_ONLY="validate_could_not_run_exit_code validate_quick_hook_fails_and_usage validate_hook_not_executable validate_skip_reason validate_quick_reports_both" bash tests/run.sh`,
then a full `bash tests/run.sh` (message trace), `bash scripts/harness-check.sh` and
`bash scripts/validate.sh quick`. Matrix row US-071.
