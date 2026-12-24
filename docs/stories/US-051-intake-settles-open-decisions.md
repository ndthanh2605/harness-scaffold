# US-051 Intake Settles Open Decisions

## Status

in_progress

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Existing behavior (what `harness-intake` tells an agent to do before
a packet is written). No hard gate: the step adds questions and removes no
requirement. It becomes L3 if it changes a lane, a gate or a risk classification
rule; that is a stop condition below.

## Product Contract

Before an agent proposes a new story packet, or fills in a draft one, it settles
the decisions the packet depends on. It lists the decisions still open, looks up
the facts itself instead of asking for them, and asks the human only the decisions
whose prerequisites are settled, in one numbered round, each with a recommended
answer. It repeats until none is open, and skips the round when none is. The
human then sees a direction before the packet is written, not first at review.

Backlog: "Intake Does Not Settle Open Decisions Before the Story Is Written".

## Relevant Product Docs

- `.claude/skills/harness-intake/SKILL.md` (Step 4, Step 6 report)
- `docs/FEATURE_INTAKE.md` (lanes; the high-risk "ask if ambiguous" line)
- `docs/EVIDENCE.md` (docs or skills for agents: a cold start)

## Acceptance Criteria

- AC1: `harness-intake` Step 4 tells the agent, before it proposes a new packet
  or fills in a draft one, to: list the open decisions; look up facts instead of
  asking for them; ask only decisions whose prerequisites are settled, in one
  numbered round, each with a recommended answer; repeat until none is open;
  skip the round when none is.
- AC2: No lane, gate, hard gate or risk classification rule changes. Steps 2, 3,
  5 and 7 are unchanged; Step 6 gains at most one report line saying how many
  decisions were settled.
- AC3: The skill stays within the rule budget (`harness-check.sh` prints no
  `warn:` for it) and cites nothing that exists only in this repository.
- AC4: A cold start (`docs/EVIDENCE.md`): a fresh agent, given a throwaway copy
  of the repository with the new skill and one ambiguous request, nothing about
  this story, lists the open decisions, looks up facts itself, and asks one
  numbered round with a recommended answer for each. Two requests, recorded
  in `## Evidence` with what passed, what failed and where it guessed.
- AC5: Before the change, past workpads are searched for a rework traced to an
  unsettled decision; what was found, or that none was, is recorded in
  `## Evidence`.

## Design Notes

- The new text sits in Step 4 because that is where a packet is proposed or a
  draft is found; Step 3 has already chosen the lane, so the questions cannot
  move it.
- `docs/FEATURE_INTAKE.md` is not changed: its flow ends at the lane choice, and
  the skill, which every task runs, now holds the step for every lane that
  writes a packet. Its high-risk line "Ask for human confirmation before
  implementation if direction is ambiguous" stays as it is.
- Tiny-lane work has no packet and is not covered.

## Invariants & Flex

- `[INVARIANT]` The lane table, the hard gates, the risk checklist and the
  status gates stay as they are. Needing to change one is L3: stop and report.
- `[INVARIANT]` AC4's proof method is a cold start by a fresh agent, not a
  reading by the author.
- `[FLEX]` Wording, the order of the sub-steps, whether the report line is added.

## Declared Files

```files
.claude/skills/harness-intake/SKILL.md
docs/stories/US-051-intake-settles-open-decisions.md
docs/stories/US-051-intake-settles-open-decisions.workpad.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
```

## Validation

Kind: docs or skills for agents (`docs/EVIDENCE.md`).

| Layer | Expected proof |
| --- | --- |
| Unit | `bash scripts/validate.sh quick` (harness-check, rule budget, shipped-file citations, installer cases) |
| Integration | none: the installer already ships the skill file |
| E2E | AC4: cold start by a fresh agent on two ambiguous requests |
| Platform | none: prose only |
| Release | none |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- The step can only work by changing a lane, a gate or a risk classification
  rule (L3).
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.

## Harness Delta

`harness-intake` Step 4 settles open decisions before a packet; Step 6 reports
how many were settled.

## Workpad

Execution state lives in `docs/stories/US-051-intake-settles-open-decisions.workpad.md`.

## Evidence

Added at the end of the story.
