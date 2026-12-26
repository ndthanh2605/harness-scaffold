---
name: harness-git-worktree
description: >
  Give a story its own git worktree and branch, and remove both once the story
  has landed, with scripts/story-worktree.sh. Invoke when a normal or
  high-risk story moves from todo to in_progress (start) and after it is done
  (remove), or when parallel agent sessions need separate working trees. Tiny
  work without a packet does not use it.
---

# Harness Git Worktree

## Goal

One worktree per story, on the story's own branch. Parallel sessions then
never share a working tree, and a push never carries another story's commits.

## Inputs

- The story ID (`US-007`), or `E07-US-007` when the ID repeats across epics,
  or `top-US-007` for the packet outside `docs/stories/epics/` when an epic
  packet shares its ID (its branch is still `story/US-007-<slug>`).
- The story packet, committed and pushed on the main branch with `## Status`
  `todo`. `start` refuses a packet that is not there yet. In PR mode
  (`.harness/git-mode` holds `pr`) the packet is written on the story branch
  instead: see `## PR Mode`.

## Start (`todo → in_progress`)

1. Create the worktree, or find the one that already exists:

   ```bash
   bash scripts/story-worktree.sh start <ID>
   ```

   It prints `worktree: <path>` and `branch: story/<ID>-<slug>` (with the
   epic in front for an epic packet). A worktree made by another tool is
   reused when it is on that branch. `start` refuses when the branch is checked
   out in the main working tree.

   It also refuses while a story listed in the packet's optional
   `## Blocked By` section (in `execplan.md` for a high-risk story) is not
   `done` on the main branch. One blocker per bullet, the ID first; an ID that
   matches no packet, or more than one, is refused too. Do the blocker first,
   or ask the human before taking it off the list. Both packets are read from
   the main branch, so an edit counts once it is pushed.

   A `warn:` line about `origin/HEAD` means it is unset or is not the remote's
   default branch, so the story branch may start from an old one. Run the
   command it names; `harness-git-pull` (step 4) then rebases onto the right
   branch.

2. Work only in that path from here on: `cd <path>`, and use absolute paths
   under it for file edits. Leave the main working tree alone.

3. Files that git ignores (`.env`, installed dependencies, build output) are
   not in a new worktree. Run the project's setup there if the gate needs it.

4. Run `harness-git-pull`, then move the packet to `in_progress` and fill in
   the workpad. The Environment stamp carries the worktree path:
   `<host>:<worktree path>@<short-sha>`.

Commit on the story branch. Do not push it before `merging`; then
`harness-git-push` lands it on the main branch as a fast-forward.

## PR Mode

When `.harness/git-mode` holds `pr`, the main branch is protected and the packet
travels on the story branch (`docs/HARNESS.md` → `### State Machine`,
**Git mode**). Start differs:

1. Take the ID from the team's tracker (`PROJ-123`), or the one the human
   gives; never compute the next local number. Pick a kebab-case slug.
2. Create the worktree before the packet exists; the slug names the branch:

   ```bash
   bash scripts/story-worktree.sh start <ID> <slug>
   ```

   It prints `worktree:` and `branch:` as above, and a `note:` that no
   `## Blocked By` was checked: with no packet on the main branch there is none
   to read. Check the stories it would list yourself; a blocker is done once
   its pull request is merged. Later runs of `start <ID>` find the branch. When
   the packet is already on the main branch, `start` reads it as in ff mode.
3. In the worktree, write the packet with `bash scripts/new-story.sh <ID>
   <slug>` (add `--high-risk` for a bundle), then go on with step 3 and 4 of
   Start. Commit the packet on the story branch.

The story branch is pushed at `in_progress → human_review`, when
`harness-git-push` (PR Mode) opens its pull request. After the host merges it,
remove the worktree as below: `remove` also accepts a branch the host merged by
squash or rebase, whose commits are not on the main branch but whose changes
are (it needs git 2.38 or later to tell; an older git refuses).

## Remove (after `done`)

1. Push the commit that sets `done` (`harness-git-push`). In PR mode, wait
   until the host has merged the pull request instead.
2. From the main working tree, not from inside the worktree:

   ```bash
   bash scripts/story-worktree.sh remove <ID>
   git pull --ff-only
   ```

   `remove` refuses when the worktree has uncommitted changes, when the
   branch has a commit that is not on the remote main branch, and when it
   cannot tell. It also refuses an unfinished rebase, `git am` or merge that
   holds work, another worktree inside this one, a git repository in a folder
   git tracks, and a folder of the story that is on another branch (also a
   worktree moved elsewhere) or left from a delete that failed. It refuses a
   folder mounted inside the worktree (unmount it first), and a per-worktree ref
   (`refs/worktree/*`) holding a commit that is not on the remote main branch
   (keep it as a branch and land it, or drop it). An `<ID>` that
   several packets carry needs its qualified form (`E07-US-007`, `top-US-007`).
   The branch is deleted only at the commit that was checked, so a later commit
   stays. Follow the fix in its message; never run `git worktree remove`
   yourself, with or without `--force`: on Windows it follows junctions, such as
   a linked `node_modules`, and empties the folder they point to. `remove`
   unlinks them first.

   Ignored files in the worktree are deleted with it, without a question; each
   path is printed as `ignored: <path>`. Copy out any you want to keep (`.env`)
   before you run it.

To abandon a story with unlanded commits, ask the human first: deleting its
branch loses them.

## Output

`start`: a worktree on the story branch, its path in the workpad.
`remove`: no worktree and no branch left for the story.

## Related Skills

- `harness-git-pull`: rebases a story branch onto the main branch.
- `harness-git-push`: lands a story branch on the main branch at `merging`.
