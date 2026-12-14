# Overview

## Current Behavior

Every story is implemented in the one working tree on `main` and pushed
straight to `origin/main` (`docs/HARNESS.md` → `### State Machine`). The
harness has no protocol for an isolated workspace per story:

- Two agent sessions in the same working tree trample each other. One
  in-repo incident: push `5d151d3..ab1fcdd` carried two US-012 commits out
  before US-012 was reviewed.
- Parallel stories that each set their packet to `in_progress` on the same
  branch make `.harness/deviation-scan` exit 1 ("several in_progress"), by
  design.
- In DienChan the maintainer already runs story worktrees through Orca, with
  no harness contract for which story a worktree owns.

## Target Behavior

Each normal-lane or high-risk story gets its own `git worktree` on branch
`story/<ID>-<slug>` (epic packets: `story/<epic>-<ID>-<slug>`), created at
`todo → in_progress` and removed at `merging → done`:

- `scripts/story-worktree.sh start <ID>` creates (or, when the branch already
  has a worktree, for example one Orca made, reports) the worktree, branched
  from the remote default branch, and prints its path.
- While `in_progress`, the agent commits on the story branch only. It syncs by
  rebasing onto the remote default branch, so history stays linear.
- At `merging`, `harness-git-push` pushes `HEAD:<default>` from the story
  branch. Git itself rejects a push that is not a fast-forward, so a moved
  `main` sends the agent back to `harness-git-pull` (rebase) and the gate.
- `scripts/story-worktree.sh remove <ID>` deletes the worktree and the branch,
  and refuses while the branch has commits not on the remote default branch.

Because the branch names the story, `deviation-scan` already resolves the
active packet from the branch, not from `in_progress` status, so parallel
stories no longer collide there.

Tiny-lane work (no packet) stays as it is: on the default branch, no worktree.

## Affected Users

- The maintainer, who runs several agent sessions at once.
- Agents executing stories in this repo and in consumer repos (the skills and
  script ship through `scripts/install-harness.sh`).

## Affected Product Docs

- `docs/HARNESS.md` → `### State Machine` (the operating model is this repo's
  product contract).
- `CLAUDE.md` Source Of Truth skill list (shipped managed block).
- New decision `docs/decisions/0010-worktree-per-story.md`, partly superseding
  ADR-0009 item 2 ("No feature branches by default").

## Non-Goals

- Autonomous task pickup (an agent choosing a `todo` story by itself).
- A PR flow. Review stays in chat; ADR-0009 items 1, 3, 4 and 5 stand.
- Orca-specific automation. The script uses plain `git worktree`; an
  Orca-created worktree on the right branch is accepted as is.
- Pushing story branches to `origin` before `merging`.
- The durable deviation log (that is US-032).
