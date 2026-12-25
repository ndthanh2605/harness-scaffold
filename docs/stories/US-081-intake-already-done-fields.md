# US-081 Intake Fills Every Field on the Already-Done Path

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (small: text only)

## Blocked By

None.

## Product Contract

`harness-intake` Step 6 names Lane, Story, Open decisions and Cleared to proceed for
the already-done path, but not **Risk flags**, **Hard gate** or **Relevant
principles**, and the report template's lane list (`<tiny | normal | high-risk>`)
does not include `n/a — already done`. Two agents could fill those fields
differently (the US-076 AC3 replay chose its own values). After this story Step 6
gives every field's value on that path, and the template's lane values include
`n/a — already done`.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "harness-intake Leaves Some Fields Open on the
  Already-Done Path"
- `docs/ROADMAP.md` → Phase 16
- `docs/stories/US-076-artifacts/replay.md` (the values the replay chose)

## Acceptance Criteria

- AC1: `harness-intake` Step 6 states, for the already-done path, the values of
  **Risk flags** (`0 — none`), **Hard gate** (`no`) and **Relevant principles**
  (`none (no implementation)`), next to the four fields it already names.
- AC2: the Intake Report template's **Lane** line lists `n/a — already done` among
  its values.
- AC3: `.claude/skills/harness-intake/SKILL.md` stays within the 200-line skill
  budget of `scripts/harness-check.sh` (196 lines).
- AC4: the shipped skill cites no repo-local story ID (the existing
  `harness-check.sh` citation rule stays clean).

## Design Notes

- One clause appended to the Step 6 already-done sentence; one value added to the
  template's Lane line. The values are the ones the US-076 replay chose, so the
  replay's report already matches the new text.
- The skill is shipped by `scripts/install-harness.sh` from this one path; there is
  no mirrored copy of the skill or its report template elsewhere.

## Invariants & Flex

- `[INVARIANT]` The other paths of Step 6 and the other template lines are
  unchanged.
- `[INVARIANT]` The skill stays at or under 200 lines.
- `[FLEX]` The exact wording of the clause.

## Declared Files

```files
.claude/skills/harness-intake/SKILL.md
docs/stories/US-081-intake-already-done-fields.md
docs/stories/US-081-intake-already-done-fields.workpad.md
docs/TEST_MATRIX.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | n/a |
| E2E | n/a (the US-076 replay's report already uses these values) |
| Platform | n/a (text only) |
| Release | `scripts/validate.sh quick`: harness-check skill budget (AC3) and story-ID citation rule (AC4) |
| Model/Property | n/a |

Verification deferred to the final pass (speed mode, orchestrator's instruction).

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

- Made: `harness-intake` Step 6 gives every report field's value on the
  already-done path; the template's Lane line lists `n/a — already done`.
- Learned: none yet.
- Proposed: none.

## Workpad

Execution state lives in `docs/stories/US-081-intake-already-done-fields.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- AC1: Step 6, the sentence after "and this report last."; AC2: the
  template's `**Lane:**` line.
- AC3: `.claude/skills/harness-intake/SKILL.md` was 196 lines at landing, 197
  after the backfill fix (budget 200); `bash scripts/harness-check.sh` passes
  (skill budget and story-ID citation rules clean).
- AC4: final `validate.sh quick` pass after Phase 16 landed (2026-12-25, Windows Git Bash): 171 passed, 4 n/a; Linux CI run 51763225930 on `main` 4093cca: 173 passed, 2 n/a.
- Backfill review (2026-12-25, workpad): prose-only change, so no red-before
  run; a walk-through of the already-done path found two wording nits, both
  fixed in `5016893` on branch `fix/phase16-backfill` (**v0 constraint:** `clear`, Step 3 not
  run on this path).
