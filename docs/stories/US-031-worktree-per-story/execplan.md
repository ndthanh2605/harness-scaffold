# US-031 Worktree Per Story — Exec Plan

## Status

merging

<!-- State machine — transition only when the gate is fully met:
  todo         → in_progress  : agent fills in US-031-worktree-per-story/workpad.md (new-story.sh created it), runs pull skill, begins implementation
  in_progress  → human_review : workpad checked, validation green, deviations recorded + ratified, no uncommitted changes
  human_review → merging      : human approves in chat, recorded in workpad Notes
  human_review → rework       : human posts actionable feedback
  rework       → in_progress  : agent resets workpad, re-implements
  merging      → done         : pushed to origin/main, test matrix updated, Evidence complete
  any          → blocked      : external blocker documented, human action needed
-->

## Lane

high-risk, 4 flags: existing behavior (state machine, `harness-git-pull`,
`harness-git-push`), public contracts (shipped skills and script),
cross-platform (worktree paths on Git Bash and Linux), multi-domain (skills,
scripts, templates, installer). No hard gate. The human chose the design on
2026-12-14: one branch `story/<ID>-<slug>` per story in its own worktree,
landed by fast-forward only onto the default branch; US-031 before US-032.

This story is itself implemented on `main` in the main working tree: the
worktree tool does not exist until it ships. US-032 is the first story to
use it.

## Workpad

Execution state lives in `docs/stories/US-031-worktree-per-story/workpad.md`.

## Goal

Each normal-lane or high-risk story runs in its own `git worktree` on a
story branch, and reaches `main` only by fast-forward, so parallel agent
sessions cannot trample each other's tree or carry unreviewed commits out.
Design: `design.md`. Proof: `validation.md`.

## Acceptance Criteria

- AC1: `story-worktree.sh start <ID>` on a fixture repo with a bare `origin`
  creates a worktree at `$STORY_WORKTREE_DIR/<ID>-<slug>` on branch
  `story/<ID>-<slug>`, whose first parent is `origin/<default>`, and prints
  `worktree: <path>` and `branch: <branch>`. A second `start` exits 0 with
  the same path and no new worktree.
- AC2: an epic packet `docs/stories/epics/E07-x/US-007-big.md` gives branch
  `story/E07-US-007-big`. With two stories `in_progress` in two worktrees,
  `.harness/deviation-scan` run in each worktree prints the
  `story packet = …` line of that worktree's own packet and does not exit 1
  for "several in_progress".
- AC3: `start` exits 1 with a fix line for an unknown ID, for an ID with two
  packets, and when the target path exists but is not that story's worktree.
- AC4: `remove <ID>` exits 1 and keeps the worktree when the branch has a
  commit not in `origin/<default>`, and when the worktree has an uncommitted
  change. After the branch is pushed as `HEAD:<default>`, `remove` exits 0,
  and both the worktree folder and the branch are gone. With no worktree and
  no branch it prints `skip` and exits 0.
- AC5: rehearsal in a temp clone of this repo: two stories in two
  worktrees, landed one after the other through the updated pull/push skill
  steps (the second one rejected first, then rebased); `git log --merges
  origin/main` is empty for the range and both worktrees are removed.
  Recorded in the workpad.
- AC6: mutation proof: every mutation listed in `validation.md` makes at
  least one `tests/run.sh` case fail, and the file is restored after each.
- AC7: `docs/HARNESS.md` state machine, `CLAUDE.md`, the new skill, the
  pull/push skills, `harness-intake` step 7, both story templates' state
  comment, `scripts/README.md`, the installer manifest and ADR-0010 describe
  the same flow; `validate.sh quick` ends `=== validate:quick passed ===`
  (manifest agreement included) and Linux CI is green after push.
- AC8: a fresh `harness-supervise` run before `human_review`; every finding
  is fixed or escalated.

## Scope

In scope:

- `scripts/story-worktree.sh` (`start`, `remove`, `path`) and its cases.
- New skill `harness-git-worktree`; story-branch steps in `harness-git-pull`
  and `harness-git-push`; the `todo → in_progress` and `merging → done`
  gates.
- ADR-0010, and a status note on ADR-0009.
- Manifest entries so consumers receive the script and skill.

Out of scope:

- Autonomous story pickup, PRs, Orca automation, pushing story branches
  before `merging`, the durable deviation log (US-032).
- Any change to `.harness/deviation-scan.example`: it already resolves the
  packet from a `story/*` branch. If AC2 shows it does not, that is a
  deviation, not a silent edit.

## Invariants & Flex

- `[INVARIANT]` Branch names `story/<ID>-<slug>` and
  `story/<epic>-<ID>-<slug>` (the format `deviation-scan` parses).
- `[INVARIANT]` The default branch only ever receives a fast-forward from a
  story branch: no merge commit, no force push.
- `[INVARIANT]` `remove` never deletes a branch with a commit missing from
  the remote default branch, and never removes a dirty worktree.
- `[INVARIANT]` The script's call surface and exit codes in `design.md` →
  `## Interface Contract`.
- `[INVARIANT]` Shipped script stays bash 3.2 compatible (no `mapfile`,
  `declare -A`).
- `[INVARIANT]` AC6 proof method: mutate the tracked script in place one
  mutation at a time, run only the affected cases (`TESTS_ONLY`), restore,
  check with `cmp`.
- `[FLEX]` Internal structure of the script, helper names, message wording
  beyond the leading `worktree:` / `branch:` / `skip` / `removed:` tokens,
  default `STORY_WORKTREE_DIR` layout details, skill prose wording.

## Declared Files

```files
scripts/story-worktree.sh
tests/run.sh
.claude/skills/harness-git-worktree/SKILL.md
.claude/skills/harness-git-pull/SKILL.md
.claude/skills/harness-git-push/SKILL.md
.claude/skills/harness-intake/SKILL.md
scripts/install-harness.sh
scripts/README.md
CLAUDE.md
README.md
docs/ADOPTION.md
docs/HARNESS.md
docs/templates/story.md
docs/templates/high-risk-story/execplan.md
docs/decisions/0010-worktree-per-story.md
docs/decisions/0009-retire-pr-gate.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
docs/stories/US-031-worktree-per-story/overview.md
docs/stories/US-031-worktree-per-story/design.md
docs/stories/US-031-worktree-per-story/execplan.md
docs/stories/US-031-worktree-per-story/validation.md
docs/stories/US-031-worktree-per-story/workpad.md
```

## Risk Classification

Risk flags:

- Existing behavior: state machine gates and two git skills change.
- Public contracts: shipped skill, script and `CLAUDE.md` block.
- Cross-platform: Windows Git Bash and Linux paths for worktrees.
- Multi-domain: skills, scripts, templates, installer, decisions.

Hard gates:

- None. No validation requirement is removed: every existing gate still
  runs, and the push still runs the full gate first.

## Work Phases

1. Discovery: done at intake (deviation-scan already parses `story/*`).
2. Design: `design.md`; ADR-0010.
3. Validation planning: `validation.md` cases and mutations.
4. Implementation: cases first (red), then the script (green), then skills
   and docs.
5. Verification: `tests/run.sh`, mutations, AC5 rehearsal, `validate.sh
   quick`, fresh `harness-supervise`.
6. Harness update: TEST_MATRIX row, backlog item archived, ROADMAP tick,
   gardener sweep at close.

## Stop Conditions

Pause for human confirmation if:

- Product behavior is ambiguous.
- Data migration or deletion risk appears (for example, `remove` would need
  to delete an unlanded branch).
- Validation requirements need to be weakened.
- Architecture direction changes.

Additionally, stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) —
record in the workpad `## Deviations`, do not silently work around — when a
planned interface/dependency/data model must change, the work needs a file not in
`## Declared Files`, an AC's proof method must change, or the only way to pass is
a workaround / suppressed warning.
