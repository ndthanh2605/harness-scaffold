# US-104 Story Templates Copy Boilerplate Into Every Packet

## Status

in_progress

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

<!-- An auto-lane story keeps normal here: intake writes `Lane: auto` in the
     workpad Notes (docs/FEATURE_INTAKE.md → Lanes, Auto). -->

## Blocked By

None.

## Product Contract

The story and workpad templates hold only text a story fills in. A normal packet
states its extra stop conditions in one line and points at the Plan Deviation
Protocol for the usual ones; it has no workpad pointer section. The normal
workpad does not mirror the packet's acceptance criteria or validation table.
`harness-git-pull` records a sync in the workpad only when it resolved a
conflict. `CLAUDE.md` and `harness-intake` agree that intake runs for every
non-trivial task; work that fits the tiny lane (`docs/FEATURE_INTAKE.md` →
`### Tiny`) states one line, `Lane: tiny`, instead of loading the skill.

Source: backlog item "Story Templates Copy Boilerplate Into Every Packet"
(`docs/HARNESS_BACKLOG.md`), approved whole by the human on 2026-12-26.

## Relevant Product Docs

- `docs/HARNESS.md` → Plan Deviation Protocol, State Machine (not edited here:
  a sibling story owns the file; the wanted wording is in the workpad Notes)
- `docs/FEATURE_INTAKE.md` → Lanes, Tiny

## Acceptance Criteria

- AC1: `docs/templates/story.md` has `## Stop Conditions` as one line,
  "Extra stop conditions: none.", pointing at `docs/HARNESS.md` →
  `### Plan Deviation Protocol`, and no `## Workpad` section; the high-risk
  `execplan.md` keeps its human-confirmation list but replaces the restated
  protocol triggers with the same pointer and drops its `## Workpad` section.
- AC2: `docs/templates/story.workpad.md` has no `## Acceptance Criteria` or
  `## Validation` section. (The high-risk workpad keeps its AC list: a bundle
  holds its acceptance criteria nowhere else.)
- AC3: `harness-git-pull` (description and steps) records a sync in the workpad
  only when it resolved a conflict and no longer records the HEAD SHA;
  `principle-default-posture` says the same.
- AC4: `CLAUDE.md` says "For every non-trivial task:"; `CLAUDE.md` and
  `harness-intake` tell tiny-lane work to state `Lane: tiny` instead of loading
  the skill, defining tiny by pointing at `docs/FEATURE_INTAKE.md` → `### Tiny`.
- AC5: a fresh normal and high-risk packet from `scripts/new-story.sh` passes
  `scripts/harness-check.sh`.

## Design Notes

- Docs, templates and skills only; no script behaviour changes.
- Existing packets under `docs/stories/` are left as they are.
- `scripts/new-story.sh` keeps its `US-XXX.workpad.md` / `US-XXX/workpad.md`
  substitutions: no template uses them now, and they are harmless.

## Invariants & Flex

- `[INVARIANT]` `harness-check.sh` packet rules (`## Status`, `## Acceptance
  Criteria`) and the workpad naming convention are unchanged.
- `[INVARIANT]` `docs/HARNESS.md` is not edited (owned by a sibling story).
- `[FLEX]` exact wording of the one-line stop conditions and the tiny-lane line.

## Declared Files

```files
docs/templates/story.md
docs/templates/story.workpad.md
docs/templates/high-risk-story/execplan.md
.claude/skills/harness-git-pull/SKILL.md
.claude/skills/harness-intake/SKILL.md
.claude/skills/principle-default-posture/SKILL.md
CLAUDE.md
docs/ADOPTION.md
tests/run.sh
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | `TESTS_ONLY="templates_no_boilerplate new_story_paths" bash tests/run.sh`; then `bash scripts/validate.sh quick` |
| E2E | n/a |
| Platform | n/a |
| Release | n/a |
| Model/Property | n/a |

## Stop Conditions

Extra stop conditions: none. (The usual ones are in `docs/HARNESS.md` →
`### Plan Deviation Protocol`.)

## Harness Delta

Templates, `harness-git-pull`, `harness-intake`, `principle-default-posture`
and `CLAUDE.md` trimmed as above. `docs/HARNESS.md` lines 166 and 256 need the
matching wording (handed to the orchestrator; see workpad Notes).

## Evidence

Verification deferred to one final orchestrator pass (speed mode): no case,
rung or check was run by this story's implementer; only `bash -n tests/run.sh`.
