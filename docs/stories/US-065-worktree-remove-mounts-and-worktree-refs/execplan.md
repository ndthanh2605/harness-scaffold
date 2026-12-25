# Exec Plan

## Status

human_review

## Workpad

Execution state lives in `docs/stories/US-065-worktree-remove-mounts-and-worktree-refs/workpad.md`.

## Blocked By

None.

## Goal

`story-worktree.sh remove` never empties a mounted folder and never drops
commits that only `refs/worktree/*` holds.

## Scope

In scope:

- Refuse a mount point at or inside the worktree (Linux, macOS); better fix text
  for a Windows mount point.
- Refuse per-worktree refs holding commits not on the remote main branch.
- Skill text, `scripts/README.md`, two test cases, TEST_MATRIX row.

Out of scope:

- The other entries of the backlog item.

## Invariants & Flex

- `[INVARIANT]` Every new check runs before anything is unlinked or deleted.
- `[INVARIANT]` Exit codes stay 0/1/2; no new option or env variable.
- `[INVARIANT]` `remove` keeps running `find_packet remove` (ambiguous bare IDs refused).
- `[FLEX]` Function names, message wording, mount table source.

## Declared Files

```files
scripts/story-worktree.sh
scripts/README.md
.claude/skills/harness-git-worktree/SKILL.md
tests/run.sh
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/stories/US-065-worktree-remove-mounts-and-worktree-refs/overview.md
docs/stories/US-065-worktree-remove-mounts-and-worktree-refs/design.md
docs/stories/US-065-worktree-remove-mounts-and-worktree-refs/execplan.md
docs/stories/US-065-worktree-remove-mounts-and-worktree-refs/validation.md
docs/stories/US-065-worktree-remove-mounts-and-worktree-refs/workpad.md
```

## Risk Classification

High-risk: a wrong check deletes user data (mounted files, commits).

## Work Phases

1. Packet. 2. Script checks. 3. Skill/README text. 4. Test cases (runs deferred).
5. Orchestrator's final pass: red-before on the old script, green, `validate.sh quick`.

## Stop Conditions

- A check that cannot run before the delete.
- A case that cannot prove the data survives.
