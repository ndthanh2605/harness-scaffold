# US-069 A Rung Opted Out With Skip States a Reason and Is Listed

## Status

human_review

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

A project opts a rung out by making `.harness/<rung>` print `skip: <reason>` as its
only output and exit 0. `scripts/validate.sh` shows the reason; a bare `skip` still
opts out (existing consumer hooks keep working) but prints a `warn:` line asking for
the reason. The `harness-gardener` skill lists every opted-out rung with its reason,
so a human is asked again whether the opt-out still applies.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "A Rung Opted Out With `skip` Is Never Asked Again"
- `docs/HARNESS.md` → `## Validation Ladder`
- `.harness/README.md` → "The honest-unconfigured rule"

## Acceptance Criteria

- AC1: A hook whose only non-blank output is `skip: <reason>` and that exits 0 opts
  its rung out; `validate.sh` prints `skip: rung '<rung>' opted out by its hook: <reason>`
  and the rung passes, without a "skipped check(s)" count.
- AC2: A bare `skip` (or `skip:` with nothing after it) still opts out, and
  `validate.sh` adds a `warn:` line naming the hook and asking for `skip: <reason>`.
  The exit code is unchanged (0).
- AC3: `skip` or `skip: <reason>` with a non-zero exit is still a failure.
- AC4: The gardener sweep (SKILL.md Step 2 and the report template) and the audit
  reference list every opted-out rung with its reason, and leave the judgment to the
  human.
- AC5: The opt-out docs (`docs/HARNESS.md`, `.harness/README.md`, the four rung
  `.example` hooks, the `validate.sh` header) teach `skip: <reason>`. No shipped text
  cites this repo's story or ledger ids.
- AC6: `case_validate_skip_reason` covers AC1-AC3; `docs/TEST_MATRIX.md` has a row.

## Design Notes

- One non-blank line is the opt-out test (was: the whole output with all whitespace
  removed equals `skip`). A hook whose only output is a single `skip: <x>` line
  used to pass "with 1 skipped check(s)"; it now reads as a rung opt-out with reason
  `<x>`. Both exit 0; a hook that ran nothing but one skipped check skipped the rung.
- The `warn:` line is printed with `log`, not a traced message function, so the
  message trace needs no entry.
- The gardener only lists; it does not decide a reason is stale.

## Invariants & Flex

- `[INVARIANT]` A bare `skip` on exit 0 still passes; `skip` with a non-zero exit
  still fails.
- `[INVARIANT]` `scripts/install-harness.sh`, `scripts/harness-check.sh` and
  `scripts/story-worktree.sh` are not edited.
- `[FLEX]` Message wording, the gardener's grep, the case name.

## Declared Files

```files
docs/stories/US-069-skip-reason.md
docs/stories/US-069-skip-reason.workpad.md
scripts/validate.sh
tests/run.sh
docs/HARNESS.md
.harness/README.md
.harness/e2e.example
.harness/integration.example
.harness/platform.example
.harness/release.example
.claude/skills/harness-gardener/SKILL.md
.claude/skills/harness-gardener/references/audit.md
docs/TEST_MATRIX.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | `case_validate_skip_reason` (reason shown, bare skip warns, non-zero exit fails) |
| Integration | `case_validate_skip_nonzero` still passes (bare `skip` unchanged) |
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

Rung opt-outs carry a reason and are listed by the gardener sweep.

## Workpad

Execution state lives in `docs/stories/US-069-skip-reason.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

2026-12-25, Windows (Git Bash). Speed mode: no case, shellcheck, harness-check or
rung was run here; all verification is deferred to the orchestrator's final pass.

- AC1-AC3: `case_validate_skip_reason` written (not yet run).
- AC4, AC5: docs and skill text updated; matrix row US-069.
