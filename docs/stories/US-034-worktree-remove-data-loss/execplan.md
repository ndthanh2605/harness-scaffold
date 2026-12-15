# US-034 Worktree Remove Data Loss — Exec Plan

## Status

in_progress

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Workpad

Execution state lives in `docs/stories/US-034-worktree-remove-data-loss/workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/high-risk-story/workpad.md`
with this bundle; the agent fills it in at the `todo → in_progress` transition.

## Goal

`story-worktree.sh remove` can no longer delete anything outside the story's own
worktree, or work it did not check.

Backlog: "Worktree Remove Can Delete Files Outside the Worktree".

## Scope

In scope:

- F1 to F5 from the overview, listing ignored paths, and the skill text.

Out of scope:

- The overview's Non-Goals.

## Invariants & Flex

- `[INVARIANT]` Every check `start` and `remove` make today stays at least as
  strict. New behavior only refuses more, or names more.
- `[INVARIANT]` Commands, arguments, exit codes and the `worktree:`, `branch:`
  and `removed:` lines.
- `[INVARIANT]` Nothing is unlinked or deleted before every check has passed.
- `[INVARIANT]` Proof: a case in `tests/run.sh` for each of F1 to F5, seen to
  fail on the old script, and a mutation for each new guard, confirmed applied.
- `[FLEX]` For F1, unlinking or refusing, message wording, helper functions.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

```files
scripts/story-worktree.sh
tests/run.sh
.claude/skills/harness-git-worktree/SKILL.md
scripts/README.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
docs/ROADMAP.md
docs/stories/US-034-worktree-remove-data-loss/overview.md
docs/stories/US-034-worktree-remove-data-loss/design.md
docs/stories/US-034-worktree-remove-data-loss/execplan.md
docs/stories/US-034-worktree-remove-data-loss/validation.md
docs/stories/US-034-worktree-remove-data-loss/workpad.md
```

## Risk Classification

Risk flags:

- Existing behavior, Cross-platform, Public contracts (a script shipped to
  consumers).

Hard gates:

- Data loss. The change only adds refusals and output. It proceeds under the
  authority the human delegated on 2026-12-15, and is reported to the human.

## Work Phases

1. Discovery.
2. Design.
3. Validation planning.
4. Implementation.
5. Verification.
6. Harness update.

## Stop Conditions

Pause for human confirmation if:

- Product behavior is ambiguous.
- Data migration or deletion risk appears.
- Validation requirements need to be weakened.
- Architecture direction changes.

Additionally, stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) —
record in the workpad `## Deviations`, do not silently work around — when a
planned interface/dependency/data model must change, the work needs a file not in
`## Declared Files`, an AC's proof method must change, or the only way to pass is
a workaround / suppressed warning.
