# Design

## Domain Model

- **Story worktree**: a `git worktree` whose checked-out branch is the
  story's branch. Exactly one per story; it owns that story and nothing else.
- **Story branch**: `story/<ID>-<slug>` for a top-level packet
  (`docs/stories/<ID>-<slug>.md` or `docs/stories/<ID>-<slug>/`), and
  `story/<epic>-<ID>-<slug>` for a packet under
  `docs/stories/epics/<epic>-*/`. This is the naming `deviation-scan`
  already parses, so no scan change is needed.
- **Default branch**: with an `origin`, only its refs count: `origin/HEAD`,
  else `origin/main`, `origin/master`, else refuse (D3). Local `main` or
  `master` is used only in a repo without `origin`. This is stricter than
  `deviation-scan`, because `remove` must prove a commit is on the remote.

Rules:

1. A story branch starts from the remote default branch, so it already holds
   the committed packet (the packet is committed on the default branch with
   `## Status` `todo` before `start`).
2. A story branch reaches the default branch only by fast-forward
   (`git push origin HEAD:<default>`). Never a merge commit.
3. A worktree is removed only when its branch is fully contained in the
   remote default branch, and its tree is clean.

## Application Flow

```text
default branch: new-story.sh → commit packet (todo)
      |
      v
story-worktree.sh start US-NNN   → prints <path>; cd <path>
      |
      v  (in the worktree, branch story/US-NNN-slug)
todo → in_progress, implement, harness-git-commit ...
harness-git-pull   → rebase onto origin/<default>
      |
      v
human_review → (approval) → merging
harness-git-push   → gate, then git push origin HEAD:<default>
                     (rejected if not fast-forward → pull again)
      |
      v
merging → done (commit, push again), then from the main working tree:
story-worktree.sh remove US-NNN
```

## Interface Contract

`<ID>` is `US-007` or, when the ID repeats across epics, `E07-US-007` (D1).
Packets are looked up on the default branch, not in the working tree, so
`start` refuses a packet that is not pushed yet.

`scripts/story-worktree.sh` (bash, no `mapfile` / `declare -A`, so bash 3.2
works):

| Call | Effect | Exit |
| --- | --- | --- |
| `start <ID>` | Resolve the packet for `<ID>`; derive the branch. If the branch is checked out in a worktree, print that path. Else `git fetch` (if `origin` exists) and `git worktree add -b <branch> <path> <default>`; if the branch exists without a worktree, add a worktree for it. Print `worktree: <path>` and `branch: <branch>`. | 0 on success; 1 with a fix line on: unknown ID, several packets for the ID, target path exists and is not that worktree |
| `remove <ID>` | Find the worktree of the story branch. Refuse when run from inside it (D1), when it has uncommitted changes, or when the branch has commits not in the remote default branch. Else `git worktree remove <path>` and `git branch -D <branch>`. | 0 removed, or nothing to remove (prints `skip`); 1 refused, with the reason and fix |
| `path <ID>` | Print the worktree path, if any. | 0 found; 1 none |
| anything else | usage line | 2 |

Path: `$STORY_WORKTREE_DIR/<ID>-<slug>` (epic: `<epic>-<ID>-<slug>`), where
`STORY_WORKTREE_DIR` defaults to `<parent of repo top>/<repo name>.worktrees`.
Overridable so tests and consumers can choose.

`DEVIATION_MAIN` forces the default branch, as in `deviation-scan`. With an
`origin` it must name a remote ref (D3).

Further refusals (D3, all exit 1 with a fix line): the registered folder is
missing or moved (the script never runs `git worktree prune`); `remove` when
HEAD is not on the story branch, or when an index flag hides changes; `start`
when the packet was renamed and the branch still has the old name. During a
rebase, `start` and `path` report the same worktree; `start` adds a `warn:`.

Skill `harness-git-worktree` (`.claude/skills/harness-git-worktree/SKILL.md`)
states when to call `start` and `remove`, the Environment stamp, and the
Orca case. `harness-git-pull` gains: on a `story/*` branch, rebase onto the
default branch (not merge). `harness-git-push` gains: on a `story/*` branch,
push only at `merging`, as `HEAD:<default>`.

## Data Model

None. Git refs and worktree metadata only. `remove` deletes a local branch
only after proving it is contained in the remote default branch, so no
commit is lost.

## UI / Platform Impact

- Git Bash on Windows and Linux CI both run `tests/run.sh`. `git worktree
  list --porcelain` prints `C:/...` paths on Windows; the script compares
  paths through `git -C <path> rev-parse --show-toplevel`, never by string
  against `pwd`.
- Consumers get the script and skill through the installer manifest
  (`harness-check.sh` enforces manifest/skill agreement).

## Observability

The script prints one line per action (`worktree:`, `branch:`, `removed:`,
`skip:`), and each refusal names its fix, in the style of the other gates.
The workpad Environment stamp records `<host>:<worktree path>@<sha>`.

## Alternatives Considered

1. **Skill prose only, no script** (the backlog's suggested diff). Rejected:
   branch naming, the containment check before delete and the existing-
   worktree case are mechanical; a script is testable in `tests/run.sh`,
   prose is not (Growth Rule: cheapest layer that can catch it).
2. **Worktree tracking `main`, no story branch.** Rejected by the human
   (2026-12-14): parallel stories would race on `main`, and
   `deviation-scan` could not tell the stories apart.
3. **Merge commit into main.** Rejected by the human (2026-12-14): history
   would stop being linear.
4. **Revive `harness-git-land`.** Rejected: its PR steps do not apply; the
   land step is one `git push HEAD:<default>` plus `remove`, which belong in
   `harness-git-push` and the new script.
5. **Worktree path `../US-XXX`** (backlog). Rejected: in a parent folder that
   holds many repos, IDs collide across repos. `<repo>.worktrees/` scopes them.
