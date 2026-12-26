# US-XXX Story Title

## Status

todo

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

tiny | normal | high-risk

<!-- An auto-lane story keeps normal here: intake writes `Lane: auto` in the
     workpad Notes (docs/FEATURE_INTAKE.md → Lanes, Auto). -->

## Blocked By

<!-- Optional. Stories that must be `done` on the main branch before this one
     starts, one per bullet with an optional note after the ID:
     `- US-007`, or `- E07-US-007` when the ID repeats across epics.
     `story-worktree.sh start` refuses until they are. Write None, or delete
     this section, when there are none. Keep the `## Blocked By` heading and
     its bullets outside code fences: the parser does not read a setext
     heading and treats any line opening with three backticks or `~~~` as a
     fence. -->

## Product Contract

Describe the behavior this story must make true.

## Relevant Product Docs

- `docs/product/...`

## Acceptance Criteria

- Criterion 1.
- Criterion 2.
- Criterion 3.

## Design Notes

- Commands:
- Queries:
- API:
- Tables:
- Domain rules:
- UI surfaces:

## Invariants & Flex

Mark load-bearing decisions so an implementer — especially a fast/weak model in
auto-accept — knows what must not change. See `docs/HARNESS.md` →
`### Plan Deviation Protocol`.

- `[INVARIANT]` <interface/signature, data model, dependency, architecture
  constraint, or AC proof method that must not change without a ratified
  deviation>
- `[FLEX]` <internal structure / naming / decomposition the implementer may
  decide freely>

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

The complete list of files this story may create, modify, rename or delete.
Touching a file not listed here is a deviation when it crosses an `[INVARIANT]` — log it in the
workpad `## Deviations`. In a harness-only repo this lists the docs, skills, and
templates the story touches; once a project adds implementation it also lists the
product source paths. One path per line inside the fence.

```files
docs/<...>
.claude/skills/<...>
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | |
| Integration | |
| E2E | |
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

Document any harness updates made or proposed because of this story.

## Workpad

Execution state lives in `docs/stories/US-XXX.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

Add commands, reports, screenshots, or links after validation exists.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-XXX-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
