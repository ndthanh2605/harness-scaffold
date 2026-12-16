# US-039 Quick Runs and Reports Both the Harness Check and the Project's Checks

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Public contracts (the output of a shipped script), Existing behavior
(`validate.sh quick`). No hard gate: no check is removed and no failure becomes a pass.

## Product Contract

`validate.sh quick` always runs the harness check and `.harness/quick`, shows the result
of both, and fails when either fails. A story record error no longer hides the project's
own checks.

Backlog: "A Story Record Error Hides All Project Checks in Quick".

## Relevant Product Docs

- `docs/HARNESS.md` (Validation Ladder)
- `.harness/README.md`

## Acceptance Criteria

- AC1: With a harness-check violation, `.harness/quick` still runs, its output is shown,
  and the rung exits 1.
- AC2: The violations are repeated after the hook's output, where output cut with `tail`
  still shows them, and the last lines say how each of the two parts ended.
- AC3: When both fail, both are named. This includes a hook that is not executable.
- AC4: A failed rung never prints `validate:quick passed`.
- AC5: A repo without a hook, a passing run and the other rungs behave as before.

## Design Notes

- A run with a record error now takes as long as a full run. `scripts/harness-check.sh`
  alone gives the quick answer.

## Invariants & Flex

- `[INVARIANT]` The rung stays as strict: every state that failed before still fails.
- `[FLEX]` Wording.

## Declared Files

```files
scripts/validate.sh
scripts/README.md
tests/run.sh
docs/HARNESS.md
.harness/README.md
docs/stories/US-039-quick-reports-both.md
docs/stories/US-039-quick-reports-both.workpad.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | new cases in `tests/run.sh`, red first, each rule killed by a mutation; `bash scripts/validate.sh quick` |
| Integration | none |
| E2E | none |
| Platform | Git Bash; Linux CI after the push |
| Release | none |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`): record in the workpad
`## Deviations` when an acceptance criterion, its proof method, or the declared file
list has to change.

## Harness Delta

The change is the delta.

## Workpad

Execution state lives in `docs/stories/US-039-quick-reports-both.workpad.md`.

## Evidence

`bash scripts/validate.sh quick`: 94 of 94 cases, shellcheck clean, no skip. The two new
cases were red first, and every one of 14 mutations of the change is caught. Details and
limits: the workpad `## Notes`.

Pushed: 438a17a..6396dd7 to origin/main on 2026-12-16. Linux CI run 49839063489 green.
