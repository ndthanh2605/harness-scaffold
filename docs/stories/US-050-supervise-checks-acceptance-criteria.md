# US-050 Supervise Checks Acceptance Criteria

## Status

in_progress

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Product Contract

`harness-supervise` reads the story's diff against its Product Contract and each
acceptance criterion, and reports three lists: missing or partial, wrong, and not
asked for. Each finding quotes the criterion it is about. Today the skill checks
declared files, deviations, reruns and evidence, but no step asks whether the diff
does what the story asked, so a dropped or wrong criterion is found only if the
reviewer happens to notice. The step stays part of a report, never an approval,
and the Hard Boundary and L3 scan keep their meaning. Source:
`docs/HARNESS_BACKLOG.md` → "Supervise Does Not Compare the Diff With the
Acceptance Criteria" (from mattpocock/skills `code-review` at `6634aff`).

## Relevant Product Docs

- `.claude/skills/harness-supervise/SKILL.md`
- `docs/EVIDENCE.md` (row "Docs or skills for agents": a cold start)
- `docs/HARNESS.md` → `## Growth Rule` (layer 5, a skill, because detection needs judgment)

## Acceptance Criteria

- AC1: `harness-supervise` has a step that reads the diff of the story's range
  (not the workpad's account of it) against the Product Contract and each
  acceptance criterion, and sorts what it finds into three lists: missing or
  partial, wrong, and not asked for. Each finding quotes the criterion (for "not
  asked for", the nearest criterion or "none") and names the file.
- AC2: the report keeps its two sections: criteria met go under "Verified"; the
  three lists go under "Needs your decision", each list present and reading
  `none` when empty. The Hard Boundary, the L3 scan and "never an approval" are
  unchanged in meaning.
- AC3: the ledger feed counts a criterion missing, partial or wrong as a defect;
  a change not asked for gets no row by itself.
- AC4: `SKILL.md` stays under the rule budget: `harness-check.sh` prints no
  `warn:` for it.
- AC5: cold start: a fresh agent given only the skill and a throwaway checkout
  with a seeded fixture branch (a real past story with one criterion dropped, one
  done wrongly and one change nobody asked for) reports the three lists, each
  with its seeded item and a quoted criterion, and does not list a correctly
  implemented criterion as missing or wrong.

## Design Notes

- Commands: none new. The step reuses the commit range from Step 1.
- Domain rules: "not asked for" is a behavior change no criterion or Product
  Contract sentence asks for. The story's own packet, workpad, tests and
  matrix row are not on that list. The workpad's ticked ACs are not evidence
  that a criterion is met.
- Seeded fixture for AC5: US-045 (`c4ed621..ac36001`, a normal story with four
  ACs and a small diff). Seeds on top of `ac36001` in a throwaway clone:
  drop the `merging` status from the new check (AC1 partial), make the check
  also fire for `in_progress` (AC2 wrong), and add an unrelated behavior (not
  asked for). The packet and workpad stay as they were, ticked.

## Invariants & Flex

- `[INVARIANT]` The report has exactly two sections; the Hard Boundary, the L3
  scan and the rule that the skill's only file write is ledger rows stay as
  they are in meaning.
- `[INVARIANT]` AC5 is proved by a fresh agent with no story context, per
  `docs/EVIDENCE.md` → Cold start; the author's own reading does not count.
- `[FLEX]` Step number and wording, where in the step order it sits, the exact
  list labels as long as the three kinds are distinct.

## Declared Files

```files
.claude/skills/harness-supervise/SKILL.md
docs/stories/US-050-supervise-checks-acceptance-criteria.md
docs/stories/US-050-supervise-checks-acceptance-criteria.workpad.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | |
| Integration | `bash scripts/validate.sh quick` green with shellcheck on Git Bash; no rule-budget `warn:` for `harness-supervise/SKILL.md` |
| E2E | Cold start (AC5): a fresh agent with only the skill text runs the new step on the seeded US-045 fixture in a throwaway clone; its three lists are compared with the seeds |
| Platform | |
| Release | |
| Model/Property | Optional unless the story owns a state machine, protocol, or invariant that example tests cannot cover: a property test or a model check (TLA+, Lean) |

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

`harness-supervise` gains an acceptance-criteria step (layer 5 of the Growth
Rule: detection needs judgment, no check can read a criterion against a diff).
Consumer repos get it on install and `--update`; their supervise reports gain
three lists under "Needs your decision".

## Workpad

Execution state lives in `docs/stories/US-050-supervise-checks-acceptance-criteria.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

Add commands, reports, screenshots, or links after validation exists.
