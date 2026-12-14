# US-025 Skipped Gate Visible

## Status

done

<!-- State machine — transition only when the gate is fully met:
  todo         → in_progress  : agent creates US-025.workpad.md from template, runs pull skill, begins implementation
  in_progress  → human_review : workpad checked, validation green, deviations recorded + ratified, no uncommitted changes
  human_review → merging      : human approves in chat, recorded in workpad Notes
  human_review → rework       : human posts actionable feedback
  rework       → in_progress  : agent resets workpad, re-implements
  merging      → done         : pushed to origin/main, test matrix updated, Evidence complete
  any          → blocked      : external blocker documented, human action needed
-->

## Lane

normal

Risk flags: Existing behavior (the shipped `scripts/validate.sh` changes its
final line), Public contracts (that line is what agents and consumers read as
the result). The exit code does not change and no validation requirement is
removed, so no hard gate applies.

## Product Contract

A rung whose hook skipped a check must not end with the same words as a rung
that ran every check. When a hook prints one or more lines that start with
`skip:` and exits 0, `scripts/validate.sh` still passes the rung (exit 0), but
its final line says how many checks were skipped and names them, for example:

```
=== validate:quick passed with 1 skipped check(s) ===
skipped: skip: shellcheck not installed (install it to lint shell gates)
```

A rung with no `skip:` line keeps the exact line `=== validate:<rung> passed ===`.
The existing whole-rung opt-out (a hook whose only output is `skip`) is not a
skipped check and keeps its current `skip: rung '<rung>' opted out by its hook`
message.

This promotes the garden ledger row `skipped-gate-reads-green` (count 4,
human decision 2026-12-13). Backlog: "A Skipped Gate Still Reads as Passed".

## Relevant Product Docs

- `docs/HARNESS.md` → `## Validation Ladder` (the `skip` opt-out rule)
- `.harness/README.md` (hook conventions)
- `docs/GARDEN_LEDGER.md` row `skipped-gate-reads-green`
- `docs/HARNESS_BACKLOG.md` item "A Skipped Gate Still Reads as Passed"

## Acceptance Criteria

- AC1: A hook that prints a `skip: <reason>` line among other output and exits
  0 makes `validate.sh <rung>` exit 0 and end with
  `=== validate:<rung> passed with N skipped check(s) ===`, followed by one
  `skipped: <line>` per skipped check. This holds for `quick` and for every
  other rung.
- AC2: A hook with no `skip:` line ends with the unchanged line
  `=== validate:<rung> passed ===`.
- AC3: The whole-rung opt-out is unchanged: a hook whose only output is `skip`
  and that exits 0 still prints `opted out` and passes; one that prints `skip`
  and exits non-zero still fails (`case_validate_skip_nonzero` still passes).
- AC4: A hook that prints a `skip:` line and exits non-zero still fails with
  `hook exit <rc>`. A skip line never turns a failure into a pass.
- AC5: The `skip:` line convention is stated where hook authors read it:
  `.harness/README.md` and `docs/HARNESS.md` → `## Validation Ladder`.
- AC6: On this repo with shellcheck hidden from `PATH`, `bash
  scripts/validate.sh quick` ends with `passed with 1 skipped check(s)` and
  names the shellcheck line. With shellcheck on `PATH` it ends with
  `=== validate:quick passed ===`.

## Design Notes

- Commands: `bash scripts/validate.sh <rung>`; `bash tests/run.sh`.
- Domain rules: a skipped check is a hook output line matching `^skip:`. Only
  `validate.sh` counts them; hooks only print. `.harness/quick` already prints
  `skip: shellcheck not installed (...)`, so it needs no change.
- The `quick` rung's base (`scripts/harness-check.sh`) prints no `skip:` lines
  today; the count covers hook output only.
- Not chosen (out of scope): `.harness/quick` searching the winget package
  folder (machine-specific, fixes one tool on one OS), and an environment
  variable that turns a skip into a failure (needs the same environment
  inheritance that already failed). Either can be a later story if the visible
  line proves not enough.

## Invariants & Flex

- `[INVARIANT]` `validate.sh` exit codes do not change: a skipped check never
  fails a rung, and never makes a failing rung pass.
- `[INVARIANT]` The line `=== validate:<rung> passed ===` stays byte-for-byte
  when no check was skipped.
- `[INVARIANT]` The whole-rung `skip` opt-out keeps its rule and message
  (US-009).
- `[INVARIANT]` Every new behavior is proved by a `tests/run.sh` case
  registered in `ALL_CASES`.
- `[FLEX]` How `validate.sh` collects the lines (from the captured `out`
  in `run_hook`, a global, or a temp file), the case names, and the exact
  wording of the `skipped:` lines.

## Declared Files

```files
scripts/validate.sh
tests/run.sh
.harness/README.md
docs/HARNESS.md
docs/TEST_MATRIX.md
docs/GARDEN_LEDGER.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/ROADMAP.md
docs/stories/US-025-skipped-gate-visible.md
docs/stories/US-025-skipped-gate-visible.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | New `tests/run.sh` cases for AC1 (quick and a non-quick rung), AC2, AC4; `case_validate_skip_nonzero` still passes for AC3. Each new case fails when the `validate.sh` change is reverted. |
| Integration | AC6: `validate.sh quick` on this repo with shellcheck hidden from `PATH`, then with it on `PATH`; output recorded in the workpad. |
| E2E | n/a (no application) |
| Platform | Linux CI (`.github/workflows/quick.yml`) green after push; Windows Git Bash local run green. |
| Release | n/a |
| Model/Property | n/a (no state machine or protocol owned) |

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

- Ledger row `skipped-gate-reads-green` moves from `proposed` to
  `promoted-L0` when this story is `done`.
- Backlog item "A Skipped Gate Still Reads as Passed" closes and is archived.

## Workpad

Execution state lives in `docs/stories/US-025-skipped-gate-visible.workpad.md`.
The agent updates it at the `todo → in_progress` transition and throughout
execution. Do not embed execution state in this packet — keep the packet a
stable contract.

## Evidence

- Commits `3ece477` (change, cases, docs), `c3705ba` (D1 ratified,
  supervise result), `49d4d2f` (approval).
- Pushed: c6a6a4f..49d4d2f to origin/main on 2026-12-14.
- Unit: `validate_skip_line_counted`, `validate_no_skip_line`,
  `validate_skip_line_fails` pass; `validate_skip_nonzero` still passes (AC3).
  The revert of `scripts/validate.sh` kills the AC1 case; mutations M1 and M2
  kill the AC2 and AC4 cases (D1, ratified). Reproduced by harness-supervise.
- Integration (AC6) on this repo: shellcheck hidden →
  `=== validate:quick passed with 1 skipped check(s) ===` and
  `skipped: skip: shellcheck not installed (install it to lint shell gates)`;
  shellcheck on `PATH` → `=== validate:quick passed ===`. 40 cases, exit 0
  both times.
- Platform: Linux CI run 49199391289 on `49d4d2f` green:
  `ok: shellcheck: shell gates clean`, `all 40 case(s) passed.`,
  `=== validate:quick passed ===`.
