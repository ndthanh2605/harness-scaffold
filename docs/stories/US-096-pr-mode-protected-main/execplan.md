# US-096 PR Mode for a Protected Main Branch — Exec Plan

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Workpad

Execution state lives in `docs/stories/US-096-pr-mode-protected-main/workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/high-risk-story/workpad.md`
with this bundle; the agent fills it in at the `todo → in_progress` transition.

## Blocked By

- US-095 (story-ID shape in one place; landed)

## Goal

A consumer repository whose host protects the main branch (required reviews or
checks) can run the harness: a per-repository git mode, `ff` (today's flow, the
default) or `pr`, where nothing is pushed to the main branch and each story lands
by a pull request that the host merges.

## Scope

In scope:

- `.harness/git-mode`: one word, `ff` or `pr`; no file is `ff`; any other content
  fails closed in `new-story.sh` and `story-worktree.sh`, naming both values.
- `story-worktree.sh` in PR mode: `start <ID> <slug>` makes the branch before the
  packet exists (name from a packet on main, else the story's branch, else the
  slug; `## Blocked By` checked only for a packet on main); `remove` also accepts
  a branch the host merged by squash or rebase (`git merge-tree --write-tree`
  leaves the main tree unchanged; git 2.38+; otherwise refuses).
- `new-story.sh` in PR mode: tracker-key wording for a taken ID, and a line saying
  to commit the packet on the story branch. No ID computation in either mode.
- `harness-git-push` gains `## PR Mode` (supervise, close-out commit, push the
  story branch, `gh pr create` with the supervise report in the body or ask the
  human, rework by merge, never merge). `harness-git-worktree`, `harness-intake`,
  `docs/HARNESS.md` (State Machine, **Git mode**), `docs/ADOPTION.md`,
  `docs/FEATURE_INTAKE.md` (Output), `.harness/README.md`, `scripts/README.md`,
  `docs/GLOSSARY.md` describe it.
- `harness-git-land` stays deprecated; its note points to PR mode.
- Four suite cases.

Out of scope:

- `harness-git-pull` (not a declared file): its step 3 still says to rebase a
  story branch; `harness-git-push` PR Mode step 6 overrides it for a pushed story
  branch. A one-line PR-mode clause there is left to the orchestrator (workpad
  Notes, open item).
- `scripts/harness-check.sh` and `scripts/list-packets.sh`: not touched; the
  status gate stays satisfiable because the close-out commit sets `done` and
  closes the backlog/roadmap item together.
- `docs/ROADMAP.md`, `docs/HARNESS_BACKLOG.md` (orchestrator closes out).
- Detecting branch protection from the host API; the mode is declared, not
  detected.

## Invariants & Flex

- `[INVARIANT]` ff mode (no file, or `ff`) is today's flow: same commands, same
  messages, same exit codes in `new-story.sh` and `story-worktree.sh`, same skill
  steps. A third argument to `start` in ff mode is a usage error (exit 2), as
  before.
- `[INVARIANT]` No new story-ID shape; `[A-Za-z]+-[0-9]+` already accepts tracker
  keys. The `duplicate-story-id` check stays.
- `[INVARIANT]` The agent never merges, approves or enables auto-merge in PR mode.
- `[INVARIANT]` An unknown git-mode value fails closed (exit 1) before anything is
  written or created.
- `[INVARIANT]` bash 3.2 for `new-story.sh` and `story-worktree.sh`.
- `[INVARIANT]` No shipped file cites a story number, this repository's ledger ids
  or a path that only resolves here.
- `[FLEX]` Message wording, the PR-body layout, where the PR Mode text sits in each
  skill.

## Declared Files

```files
.claude/skills/harness-git-push/SKILL.md
.claude/skills/harness-git-worktree/SKILL.md
.claude/skills/harness-git-land/SKILL.md
.claude/skills/harness-intake/SKILL.md
.harness/README.md
docs/HARNESS.md
docs/ADOPTION.md
docs/FEATURE_INTAKE.md
docs/GLOSSARY.md
docs/TEST_MATRIX.md
scripts/new-story.sh
scripts/story-worktree.sh
scripts/README.md
tests/run.sh
docs/stories/US-096-pr-mode-protected-main/overview.md
docs/stories/US-096-pr-mode-protected-main/design.md
docs/stories/US-096-pr-mode-protected-main/execplan.md
docs/stories/US-096-pr-mode-protected-main/validation.md
docs/stories/US-096-pr-mode-protected-main/workpad.md
```

## Acceptance Criteria

- AC1: With no `.harness/git-mode`, or `ff` in it, `new-story.sh` and
  `story-worktree.sh` behave as before (ff messages, a slug for `start` is a usage
  error, an unpushed packet is refused). Proof: case `git_mode_absent_is_ff`, and
  every existing new-story and story-worktree case unchanged.
- AC2: Any other content (`trunk`, two lines, empty, `PR`) makes both scripts exit
  1 with a message naming `ff` and `pr`, writing no packet and making no worktree.
  Proof: case `git_mode_unknown_fails_closed`.
- AC3: In PR mode `new-story.sh` takes a tracker key (`PROJ-123`), refuses a taken
  one with the tracker as the fix, and says to commit on the story branch. Proof:
  case `new_story_pr_mode`.
- AC4: In PR mode `story-worktree.sh start` names the branch from a packet on
  main, the story's branch, or the slug, refuses a missing slug, a bad slug and a
  slug that contradicts the packet or the branch, and notes that no Blocked By was
  checked; `remove` refuses an unmerged branch and removes a squash-merged one.
  Proof: case `story_worktree_pr_mode`.
- AC5: `docs/HARNESS.md` → State Machine, `harness-git-push`, `harness-git-worktree`,
  `harness-intake`, `docs/ADOPTION.md` and `.harness/README.md` describe PR mode:
  the packet on the story branch, the close-out commit as the last before review,
  the supervise report in the PR body, the host's merge as `merging → done`, the
  agent never merging. Proof: review of the diff (docs only).

## Risk Classification

Risk flags:

- Changes the shipped git workflow for every consumer (L3: feature workflow),
  approved by the human 2026-12-26.
- Touches the gate scripts `new-story.sh` and `story-worktree.sh`.

Hard gates:

- None of the intake hard gates; high-risk by the L3 workflow change.

## Work Phases

1. Discovery: State Machine, git skills, `story-worktree.sh`, `new-story.sh`, the
   suite's case registration and message trace.
2. Design: decisions in the workpad.
3. Validation planning: four cases.
4. Implementation.
5. Verification: deferred to the orchestrator's one final pass (speed mode).
6. Harness update: docs listed above.

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) when ff-mode
behaviour would change, a file outside `## Declared Files` must change, or an
existing assertion would have to be dropped.

## Harness Delta

A declared git mode; PR-mode steps in the shipped git skills and the State
Machine; `story-worktree.sh remove` recognises a squash or rebase merge in PR mode.

## Evidence

Cases `git_mode_absent_is_ff`, `git_mode_unknown_fails_closed`, `new_story_pr_mode`, `story_worktree_pr_mode` pass; the doctor skip for `.harness/git-mode` was added in a984fcc. Landed: fast-forward on main (this repository is in ff mode). Phase 21 final pass (orchestrator, speed mode, 2026-12-26): Git Bash `validate.sh quick` on 7f10182 failed 4 of 186 cases (`deviations_filter_story`, `doctor_clean_install`, `doctor_lists_problems`, `cdpath_root_lookup`), fixed in a984fcc; the 4 cases then passed with shellcheck 0.12.0 clean; `bash scripts/wsl-gate.sh` on a984fcc: 174 passed, 12 n/a, exit 0; pushed 934d6d5..a984fcc; Linux CI run 51895626266 green. Red-before proofs and a per-story independent review were skipped (speed mode).
