# US-076 Intake Names the Already-Done Path

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (small: text only)

## Blocked By

None.

## Product Contract

The US-066 cold start on an already-done request still had to guess three things in
`harness-intake` Step 6: the report's form on that path (it wrote lane "normal
(provisional)"), whether the "what should change?" question counts as an open
decision, and what fills the "facts and the proposal" slot when there is no
proposal. After this story Step 6 says, in one place, that the facts stand in for
the proposal, that the question is the one open decision, and what the Lane, Story,
Open decisions and Cleared to proceed fields read on that path.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "Intake Gaps Left From the US-066 Cold Start"
- `docs/stories/US-066-artifacts/results.md` (the gaps as observed)

## Acceptance Criteria

- AC1: `harness-intake` Step 6 states, for the already-done path, what fills the
  facts-and-proposal slot, that the question counts as one open decision, and the
  values of **Lane**, **Story**, **Open decisions** and **Cleared to proceed**.
- AC2: `.claude/skills/harness-intake/SKILL.md` stays within the 200-line skill
  budget of `scripts/harness-check.sh` (194 lines).
- AC3: one fresh-agent replay of the US-066 already-done request fills the report
  without guessing on those three points.

## Design Notes

- Four lines appended to the paragraph that already orders facts, questions and
  report; the report template itself is unchanged so other paths read as before.

## Invariants & Flex

- `[INVARIANT]` The Intake Report template and the other paths of Step 6 are
  unchanged.
- `[INVARIANT]` The skill stays at or under 200 lines.
- `[FLEX]` The exact wording of the field values.

## Declared Files

```files
.claude/skills/harness-intake/SKILL.md
docs/stories/US-076-intake-already-done.md
docs/stories/US-076-intake-already-done.workpad.md
docs/TEST_MATRIX.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | n/a |
| E2E | one fresh-agent replay of the US-066 already-done request (AC3) |
| Platform | n/a (text only) |
| Release | `harness-check.sh` skill budget (AC2) |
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

- Made: `harness-intake` Step 6 names the report's form on the already-done path.
- Learned: none yet.
- Proposed: none.

## Workpad

Execution state lives in `docs/stories/US-076-intake-already-done.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- AC1: Step 6 paragraph after "and this report last." (this branch).
- AC2: `wc -l .claude/skills/harness-intake/SKILL.md` → 194 (a line count, not a
  check run).
- AC3: run in the post-landing review: one fresh agent, given only the US-066
  prompt, wrote the already-done report and changed no file (pass). Prompt, reply
  and score: `docs/stories/US-076-artifacts/replay.md`; see also the workpad's
  `## Backfill review (2026-12-25)`.
