# US-065 Overview

## Current Behavior

Two data-loss cases left by US-034 (backlog item "Story Worktree Script Edge
Cases Left After US-034"):

- A folder mounted inside the story worktree (a bind mount on Linux, a mounted
  volume) is emptied by the delete, which then fails with exit 1.
- Commits that only a per-worktree ref (`refs/worktree/*`) holds are dropped
  with the worktree's git folder, with exit 0.

## Target Behavior

`remove` refuses both before anything is unlinked or deleted, names the mount
point or the refs, and prints the fix (unmount; keep the ref as a branch and
land it, or drop it). A per-worktree ref whose commit is already on the remote
main branch does not block.

## Affected Users

- Anyone running `story-worktree.sh remove`, here and in consumer repos.

## Affected Product Docs

- `.claude/skills/harness-git-worktree/SKILL.md`
- `scripts/README.md`

## Non-Goals

- Handling either case automatically (unmounting, rescuing refs): refusing with
  a fix is safer.
- Other per-worktree refs (`refs/bisect/*`, `refs/rewritten/*`): an unfinished
  bisect or rebase is already refused or holds only reachable commits.
- The other entries of the backlog item (submodules etc.).
