# US-053 Story Worktree Edge Cases

## Status

done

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
After US-034", normal-lane entries only. The entry about a top-level packet
that shares its ID with an epic packet moved to a follow-up (workpad D1).

## Relevant Product Docs

- `.claude/skills/harness-git-worktree/SKILL.md`
- `docs/decisions/0010-worktree-per-story.md`

## Acceptance Criteria

- AC1 (ambiguous ID): when several packets on the main branch carry a bare
  `<ID>`, and the branch `remove <ID>` would delete is an epic story's,
  `remove` refuses with the message `start` prints and deletes nothing. The
  epic-qualified ID removes it. A branch without an epic is still removed by
  the bare ID, which is its only name.
- AC2 (top-level ID shared with an epic): moved out of this story to a
  follow-up, ratified 2026-12-24 (workpad deviation D1). It needs a change to
  `.harness/deviation-scan`.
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

Non-goals: a qualified form for a top-level packet that shares its ID with an
epic packet (follow-up, D1), submodules (the backlog entry asks for no more
than a clearer message; the current one already names them), a mount point
inside the worktree, and commits that only `refs/worktree/*` holds (both
high-risk, later story).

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
- Follow-up, to stay in `docs/HARNESS_BACKLOG.md` with the two high-risk
  entries: the qualified form for a top-level packet (AC2). Workpad D1 holds
  the proposed change to `.harness/deviation-scan.example` and the script.

## Workpad

Execution state lives in `docs/stories/US-053-story-worktree-edge-cases.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

Landed 2026-12-24:

- `bash scripts/validate.sh quick` passed (143/143 cases, Git Bash, 11 min 13 s) on the head before the last docs-only rebase; `harness-check.sh` passed after it.
- Pushed `e068032..d3b1a6a`. Linux CI run 51594986064 is green.

AC2 moved to a follow-up (workpad D1, ratified). The other criteria are built
and were first proved on code commit `4632466` over base `0c86ca3` (the bullets
below up to deviation-scan), on Windows 10 Git Bash unless said otherwise. The
branch was then rebased onto `origin/main` `fd9f1e9` (US-049, US-052); the code
commit is now `c8d97cb`, and the last
bullets are the checks after the rebase.

- Before the change: the four new cases failed on the unchanged script (4 of 4),
  each with the backlog's symptom.
- Mutants: eight one-line breakages of the changed script, each run against its
  case, all caught: AC1 asking the packets for every branch; AC3 without the
  unset warning, and without the `DEVIATION_MAIN` guard; AC4 without the commit
  id, without the in-use check, and without dropping the config section; AC5
  without the numbered admin name, and without the missing-folder refusal.
- `TESTS_JOBS=4 bash scripts/validate.sh quick`: shellcheck 0.12.0 clean,
  `tests/run.sh: all 137 case(s) passed.`, `=== validate:quick passed ===`,
  39 min 32 s on a loaded machine. A full run also checks that a case prints
  every `fail` message (AC6); the two `warn:` lines are asserted by
  `story_worktree_start_origin_head`.
- Linux (WSL Debian, git 2.47.3, bash 5.2), committed tree: `bash tests/run.sh`
  exit 0, 126 passed, 11 not applicable (9 scout cases without the language
  pack, 2 junction cases).
- `bash .harness/deviation-scan.example`: `deviation-scan: clean.`
- After the rebase: `find_packet` keeps US-052's message text (the ID built
  from `EPIC` and `ID`, so `status_on_main` need not set `WANT`) and US-053's
  `remove` guard; `start` warns about `origin/HEAD`, then checks blockers.
  Every `story_worktree_*` case, US-052's included: `tests/run.sh: all 28
  case(s) passed.` `bash scripts/harness-check.sh`: `55 story packet(s)
  validated, no violations.` shellcheck 0.12.0 (Windows) and 0.9.0 (WSL) with
  `--exclude=SC2015` on `scripts/*.sh .harness/*.example .harness/quick
  tests/run.sh`: clean. The full `validate.sh quick` was not rerun here; it
  runs at landing.
- At landing, on `a7e41fb`: `validate.sh quick` passed, `tests/run.sh: all 143
  case(s) passed.`, `=== validate:quick passed ===`.
- Independent `harness-supervise` on `a7e41fb`, 2026-12-24: no defect, no L3
  item. It reran the 28 `story_worktree_*` cases (all passed), showed the four
  new cases fail against the script from `fd9f1e9`, and killed one more mutant
  (`update-ref -d` without the old value).
- Cold start of the changed skill text (by the supervise pass, on a copy with
  this story's packet, workpad, backlog item, ROADMAP line and matrix row
  removed): a fresh agent in a consumer clone whose `origin/HEAD` was stale saw
  the `warn: origin/HEAD is origin/main, but the remote's default branch is
  trunk` line, ran `git remote set-head origin -a`, and rebased onto
  `origin/trunk`. Its one guess touching this story: `start` reads the packet
  and its blockers from the stale main before the fix; the warning prints first.

Not covered:

- git 2.48 or newer, which by default sets a missing `origin/HEAD` on fetch;
  the case switches that off.
- AC5 knows a worktree by the folder name it was first made with. One that
  another tool made under another name, then switched off the story branch, is
  still not recognized; `remove` deletes the landed branch as before.
- AC1 leaves one guess: when a top-level and an epic packet share an ID and only
  the top-level story has a branch, `remove <ID>` removes it, also when the
  epic story was meant.
