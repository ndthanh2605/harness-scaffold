# Design

## Domain Model

Git mode: `ff` | `pr`, read from `.harness/git-mode` (blanks and line ends
stripped). Absent file = `ff`. Anything else = refusal (exit 1).

## Application Flow

PR mode, per story:

1. ID from the tracker (or given). `story-worktree.sh start <ID> <slug>` creates
   `story/<ID>-<slug>` from the main branch; `new-story.sh` writes the packet in
   the worktree; the packet is committed on the story branch.
2. Work as usual on the branch.
3. `in_progress → human_review`: `harness-supervise`, then the close-out commit
   (status `done`, Evidence with `Landed: by the merge of the pull request from
   story/<ID>-<slug>.`, test matrix row, backlog/roadmap close-out), then
   `harness-git-push` PR Mode: gate, secret scan, `git push -u origin HEAD`,
   `gh pr create` with the supervise report in the body (or ask the human).
4. Rework: fixes pushed to the same branch; main taken in by merge, never rebase.
5. The host merges (`merging → done`); `story-worktree.sh remove <ID>`.

## Interface Contract

- `story-worktree.sh start <ID> <slug>`: accepted only in PR mode; in ff mode a
  third argument is the usage error it was (exit 2).
- New refusals (exit 1): unknown git mode (both scripts); bad slug; slug that
  contradicts the packet on main; slug that contradicts the existing branch; no
  packet, no branch and no slug; `remove` of a branch whose changes are not on
  main (PR mode).
- New `note:` line on `start` without a packet on main.
- `new-story.sh` in PR mode: taken-ID message ends "take the story's own key from
  your tracker"; one extra line about committing on the story branch.

## Data Model

One optional file, `.harness/git-mode`. Not shipped by the installer.

## UI / Platform Impact

CLI only. `remove`'s squash/rebase detection needs git 2.38
(`merge-tree --write-tree`); an older git refuses (fails closed).

## Observability

The `note:` line on `start`; the PR body carries the supervise report.

## Alternatives Considered

1. Revive `harness-git-land` as the PR-mode step (back into the install
   manifest). Rejected: it merges the PR itself and runs a post-merge close-out
   that needs a second PR on a protected branch; folding a `## PR Mode` section
   into `harness-git-push` is the smaller change and needs no manifest edit.
2. Ship `.harness/git-mode.example`. Rejected: the setting is one word; an
   example adds a manifest entry and a file to keep current for no gain. It is
   documented in `.harness/README.md` and `docs/ADOPTION.md`.
3. Close out (status `done`) after approval, before the host merges. Rejected: a
   push after approval dismisses approvals on hosts that dismiss stale reviews,
   and a close-out after the merge needs another PR. The close-out is the last
   commit before review, so the merge carries it.
4. Detect a squash merge with the host's API (`gh pr view --json state`).
   Rejected: host-specific and needs `gh`; `git merge-tree --write-tree` answers
   from git alone.
