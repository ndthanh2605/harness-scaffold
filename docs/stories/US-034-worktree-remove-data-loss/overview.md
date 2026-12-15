# US-034 Overview

## Current Behavior

`scripts/story-worktree.sh remove` can report success after deleting work it
was never meant to touch. Found by an independent review of US-031 on
2026-12-15; F1 was reproduced a second time by the main session.

- **F1 (critical, Windows).** `git worktree remove` follows NTFS junctions. With
  `node_modules` in the worktree linked to the main tree's, the main tree's
  folder is emptied, with exit 0.
- **F2 (high).** A second worktree nested in an ignored folder of the story
  worktree is deleted together with its uncommitted work.
- **F3.** When the worktree is switched to another branch, `remove` reports "no
  worktree" and deletes the story branch.
- **F4.** `start` hands out the main working tree when the story branch is
  checked out there.
- **F5.** When the delete fails halfway, a second `remove` reports success and
  leaves the folder behind, which then blocks `start`.
- Ignored files such as `.env` are deleted without being named.

## Target Behavior

`remove` deletes only the story's own worktree folder and landed branch. It
refuses when it cannot do that safely, and names what it deletes that git does
not track. `start` never hands out the main working tree.

## Affected Users

- Anyone running stories in worktrees, here and in consumer repos.

## Affected Product Docs

- `.claude/skills/harness-git-worktree/SKILL.md`
- `docs/decisions/0010-worktree-per-story.md` (item 4, unchanged)

## Non-Goals

- A `--force` option.
- Submodule support, ambiguous bare IDs in `remove`, and the other F6 findings
  of the review: record them in the backlog.
- Refusing on ignored files. They are listed only; refusing would stop every
  `remove` in a repo with installed dependencies. The human may still choose it.
