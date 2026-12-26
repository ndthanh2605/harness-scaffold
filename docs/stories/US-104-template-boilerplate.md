# US-104 Story Templates Copy Boilerplate Into Every Packet

## Status

done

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

- `docs/HARNESS.md` → Plan Deviation Protocol, State Machine (two lines
  changed after the sibling story landed; see workpad D1)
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
README.md
.claude/skills/harness-git-worktree/SKILL.md
docs/ADOPTION.md
docs/HARNESS.md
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

- Approved whole by the human (2026-12-26), including the tiny-lane `Lane: tiny` line in `CLAUDE.md` and `harness-intake`. Two `docs/HARNESS.md` lines aligned by the orchestrator in fb3b725 (workpad D1, ratified).
- Orchestrator final pass (speed mode): Git Bash `validate.sh quick` on fb3b725: 200 passed, 5 n/a, shellcheck SC2016 in the new case fixed in c346039 (shellcheck clean, case rerun green); `bash scripts/wsl-gate.sh quick` on c346039: 193 passed, 12 n/a; harness-check 106 packets clean. Pushed: 2a1e8b5..c346039 to origin/main on 2026-12-26 (7d8cb49 is the gardener sweep's ledger commit). Linux CI run 51933319806: 203 passed, 2 n/a, shellcheck clean.
- Skipped by speed mode: red-before proof and an independent `harness-supervise` pass; `human_review → merging` approved by the orchestrator under the user's go-ahead.
- Backfill (2026-12-26): independent supervise not clean (deviation-scan lost its push-to-main diff base; tiny rule missing from README.md and CLAUDE.md); fixed in cbdb0fb (red before: the new guard), 9f5848d, D2 in b259c43; re-check clean apart from wording, fixed. Pushed: c82d664..b4ac82b to origin/main on 2026-12-26. Final pass on b4ac82b: Git Bash `validate.sh quick` 201 passed, 5 n/a, shellcheck clean; `wsl-gate.sh quick` 194 passed, 12 n/a; Linux CI run 51950523058: 204 passed, 2 n/a.
