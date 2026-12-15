# 0010 One Worktree and Branch per Story, Landed by Fast-Forward

Date: 2026-12-15

## Status

Accepted — 2026-12-15. Supersedes item 2 ("No feature branches by default")
of `docs/decisions/0009-retire-pr-gate.md`; the rest of 0009 stands.

## Context

Decision 0009 put every story directly on `main`, because a branch without a
PR bought nothing for one agent at a time. Since then several agent sessions
run at once. Two sessions shared this working tree on 2026-12-08, and push
`5d151d3..ab1fcdd` carried US-012 commits out before their review. Two
stories `in_progress` on one branch also stop `deviation-scan`, which cannot
tell which one is active. The DienChan consumer already runs story worktrees
with no contract for which story each one owns.

## Decision

1. Each normal or high-risk story runs in its own `git worktree` on branch
   `story/<ID>-<slug>` (`story/<epic>-<ID>-<slug>` in an epic). Tiny work
   stays on the main branch.
2. `scripts/story-worktree.sh` creates and removes the worktree;
   `harness-git-worktree` says when.
3. A story branch syncs by rebase and reaches the main branch only as a
   fast-forward (`git push origin HEAD:<main>`), at `merging`. No merge
   commit, no force push, no push of the story branch itself.
4. A worktree and its branch are removed only when every commit is on the
   remote main branch and the tree is clean.

## Alternatives Considered

1. Worktrees without a story branch. Rejected: the stories would race on
   `main`, and nothing would name the story a worktree owns.
2. Merge commits. Rejected: the history would stop being linear.
3. Bringing back `harness-git-land`. Rejected: landing is one push.

## Consequences

Positive:

- Parallel sessions cannot touch each other's files or publish each other's
  commits.
- `deviation-scan` reads the active story from the branch name.

Tradeoffs:

- One more step at each end of a story, also for a single session.
- A new worktree lacks ignored files, so a project may need setup there.
- Until `merging`, the commits exist only on the local machine.

## Follow-Up

- US-032: a list of deviations across all stories.
