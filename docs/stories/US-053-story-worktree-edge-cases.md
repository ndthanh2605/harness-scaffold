# US-053 Story Worktree Edge Cases

## Status

in_progress

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Product Contract

`scripts/story-worktree.sh` stops guessing in the states US-034 left open:

- `remove` does not let a bare ID that `start` refuses as ambiguous pick an
  epic story.
- `start` says so when the main branch it takes may not be the remote's.
- `remove` deletes the story branch only at the commit it checked.
- `remove` refuses, instead of deleting the branch, when the story's worktree
  was moved and switched to something else.

Source: `docs/HARNESS_BACKLOG.md` → "Story Worktree Script Edge Cases Left
After US-034", normal-lane entries only.

## Relevant Product Docs

- `.claude/skills/harness-git-worktree/SKILL.md`
- `docs/decisions/0010-worktree-per-story.md`

## Acceptance Criteria

- AC1 (ambiguous ID): when several packets on the main branch carry a bare
  `<ID>`, and the branch `remove <ID>` would delete is an epic story's,
  `remove` refuses with the message `start` prints and deletes nothing. The
  epic-qualified ID removes it. A branch without an epic is still removed by
  the bare ID, which is its only name.
- AC2 (top-level ID shared with an epic): a top-level packet that shares its ID
  with an epic packet can be started by a qualified form. Not met: it needs a
  change to `.harness/deviation-scan` (workpad deviation D1).
- AC3 (stale main branch): `start` prints a `warn:` line that names
  `git remote set-head origin -a` when `origin/HEAD` is unset or is not the
  remote's default branch, and still exits 0. No warning when they agree or
  when `DEVIATION_MAIN` sets the main branch.
- AC4 (checked commit): `remove` deletes the story branch only while it is the
  commit that was checked to be on the main branch; a commit made in between
  keeps the branch and `remove` exits 1. It still refuses to delete a branch
  that a worktree has checked out, or is rebasing or bisecting. The branch's
  git config section goes with the branch, as before.
- AC5 (moved and switched): when no worktree is on the story branch, but the
  story's worktree was moved to a folder without the story's name and is not on
  that branch, `remove` refuses, names the folder and the way out, and the
  branch stays.
- AC6 (proof): every new message is printed by a case (US-043 rule), and each
  new case fails against the script without its change.

Non-goals: submodules (the backlog entry asks for no more than a clearer
message; the current one already names them), a mount point inside the
worktree, and commits that only `refs/worktree/*` holds (both high-risk, later
story).

## Design Notes

- Commands: `story-worktree.sh start|path|remove <ID>`. No new argument forms.
- Domain rules:
  - AC1 asks the packets only when the found branch carries an epic, so a
    top-level story is never left without a name that removes it.
  - AC3 asks the remote with `git ls-remote --symref origin HEAD`: one more
    round trip on `start`. It only warns; it does not change the refs.
  - AC4 uses `git update-ref -d <ref> <sha>`. Unlike `git branch -D`, it does
    not look at the worktrees and keeps the config section, so the script does
    both.
  - AC5 reads the name git gave the worktree's admin folder under
    `worktrees/` in the common git folder: it is the first folder's name, and
    `git worktree move` keeps it. Refusing was chosen over recognizing and
    removing that worktree: the human may have reused it for other work.

## Invariants & Flex

- `[INVARIANT]` Commands, exit codes and the branch names `story/<ID>-<slug>`
  and `story/<epic>-<ID>-<slug>` stay. `.harness/deviation-scan.example` is not
  changed.
- `[INVARIANT]` No state in which `remove` refused before lets it delete now;
  the changes to `remove` only add refusals or narrow a deletion.
- `[INVARIANT]` Each met criterion is proved by a `tests/run.sh` case in
  throwaway repositories that fails without the change.
- `[FLEX]` Function names and decomposition, message wording.

## Declared Files

```files
scripts/story-worktree.sh
tests/run.sh
.claude/skills/harness-git-worktree/SKILL.md
docs/stories/US-053-story-worktree-edge-cases.md
docs/stories/US-053-story-worktree-edge-cases.workpad.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
```

The last four are for the closing edits of the story; the implementer of this
branch does not edit them.

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | `tests/run.sh` `story_worktree_*` cases in throwaway repositories, one per met criterion; each new case fails against the script without its change |
| E2E | n/a |
| Platform | `validate.sh quick` (with shellcheck) on Windows Git Bash |
| Release | n/a |
| Model/Property | n/a |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- A planned interface, signature, dependency, or data model does not work as
  specified and must change.
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.
- The only way to make something pass is a workaround, `TODO`/`FIXME`/`HACK`,
  or a suppressed warning / type error.
- An architecture constraint must be bent.

## Harness Delta

- `harness-git-worktree` skill: the new warning and refusals.
- Follow-up for AC2: see workpad deviation D1 for the proposed change.

## Workpad

Execution state lives in `docs/stories/US-053-story-worktree-edge-cases.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

Not recorded yet.
