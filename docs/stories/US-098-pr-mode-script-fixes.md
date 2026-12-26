# US-098 Fix the PR-mode and deviations.sh defects found in the Phase 21 backfill

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None.

## Product Contract

The PR mode of US-096 and the deviations list behave as their docs say on a
consumer's machine:

- In PR mode, `story-worktree.sh start` finds a story branch that exists only
  on origin (pushed from another clone) and makes the local branch track it,
  instead of making a fresh same-name branch from main.
- In PR mode, `remove` takes a branch the host merged by squash or rebase even
  after the main branch has moved on, and never reads an unmerged branch as
  merged because a `.gitattributes` merge driver dropped the branch's side.
  When it cannot tell, it refuses with a message that names both
  possibilities (not merged yet, or main changed the same lines since) and how
  to delete a merged branch by hand. ff mode still refuses a squash-merged
  branch. The "never delete an unmerged branch" guarantee is unchanged.
- `.harness/git-mode` ignores only blanks and line ends around the word (and a
  UTF-8 BOM before it); a blank inside fails closed; a UTF-16 file is refused
  with a message naming the encoding. Both copies of `read_git_mode` stay
  identical.
- `story-worktree.sh start <ID> ""` is a usage error (exit 2) again, and the
  usage text names the `start <ID> <slug>` form.
- `deviations.sh` lists any number of workpads: the workpad list does not
  travel in one environment variable (Linux caps one at 128 KiB, E2BIG).

## Relevant Product Docs

- `.harness/README.md` → Optional: git mode
- `scripts/README.md` → `story-worktree.sh`
- `docs/stories/US-096-pr-mode-protected-main/execplan.md`

## Acceptance Criteria

- AC1 (D1): in PR mode `start PROJ-7` and `start PROJ-8 signup`, with the
  story branch only on origin, check it out at origin's commit with
  `origin/story/...` as upstream; a slug naming another branch is refused
  naming `origin/story/...`.
- AC2 (D2): a squash-merged branch is removed after main changed the next line
  of the same file.
- AC3 (D4): with `merge=union` on a changed path, an unmerged branch whose side
  the driver drops is not removed; the refusal names both possibilities.
- AC4: a `gh` on PATH saying the pull request with this head is merged does
  not make `remove` delete an unmerged branch; a change that differs from
  main's only in whitespace (YAML nesting) is refused.
- AC5: ff mode `remove` refuses a squash-merged branch.
- AC6 (D5, parser): `p\nr`, `f f`, `p\tr` fail closed; ` pr ` with blanks
  around it and a UTF-8 BOM before `pr` or `ff` work; UTF-16 is refused naming
  the encoding, in both scripts; an L1 case fails when the two `read_git_mode`
  bodies differ.
- AC7: `start US-101 ""` exits 2 in ff and PR mode; usage names
  `story-worktree.sh start <ID> <slug>`.
- AC8: `deviations.sh` lists 1,501 workpads with 80-character slugs on Linux.

## Design Notes

- D1: `find_branch` also reads `refs/remotes/origin/story/` in PR mode once
  `resolve_main` has fetched (one `for-each-ref` over both prefixes); a local
  branch of the same name wins. `start` makes the branch with
  `git worktree add --track -b <branch> <path> origin/<branch>`. PR mode
  fetches with `--prune`, so a branch the host deleted is not checked out again.
- D2/D4: `pr_merged` answers yes only when merging the tip into a commit C
  gives C's tree, for C = main, then each commit since the fork point that
  changed every path the branch changed (the squash commit itself), newest
  first. Git alone decides (supervise follow-up): no patch-id match (it ignores
  whitespace) and no `gh` answer (it can speak for another base branch or
  repository). It
  answers no when a changed path has a `merge` attribute naming a driver (only
  unspecified, set and unset pass: the built-in text and binary merges), runs
  with `merge.default` emptied and `merge.renormalize=false`, and a path git
  quotes answers no.
- read_git_mode: kept as two identical copies (each script runs alone, and a
  shared file would need an install-manifest change); `git_mode_reader_one`
  diffs them.
- deviations.sh: the `--ids` list goes to awk on stdin (`<<<`), read in BEGIN
  with `getline < "/dev/stdin"` (gawk, mawk and BSD awk support it); the
  workpads stay the file arguments.

## Invariants & Flex

- `[INVARIANT]` `remove` never deletes a branch whose changes it cannot find on
  the main branch.
- `[INVARIANT]` ff mode behaviour is unchanged.
- `[FLEX]` the order and wording of the PR-mode merged checks.

## Declared Files

```files
scripts/story-worktree.sh
scripts/new-story.sh
scripts/deviations.sh
tests/run.sh
scripts/README.md
.harness/README.md
docs/TEST_MATRIX.md
docs/stories/US-098-pr-mode-script-fixes.md
docs/stories/US-098-pr-mode-script-fixes.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `git_mode_reader_one` (L1 diff of the two copies) |
| Integration | the `tests/run.sh` cases in Evidence, each red before the fix and green after |
| E2E | n/a |
| Platform | `deviations_many_workpads` on Linux (WSL Debian, mawk) |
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

No new knob, file or dependency: PR mode `remove` decides from git alone and
asks no outside tool (`gh` included).

## Workpad

Execution state lives in `docs/stories/US-098-pr-mode-script-fixes.workpad.md`.

## Evidence

Targeted runs only (details in the workpad `## Validation`):

- Red on the 6ec8146 scripts, green after: `git_mode_blanks_and_encoding`,
  `git_mode_reader_one`, `story_worktree_empty_slug`,
  `story_worktree_pr_remote_branch`, `story_worktree_pr_merged_main_moved`,
  `story_worktree_pr_merge_driver` (the unmerged branch was deleted before),
  `story_worktree_pr_gh_ignored`. `story_worktree_ff_refuses_squash` guards
  unchanged behaviour: green on both.
- `deviations_many_workpads`: n/a on Windows; on WSL Debian red on the 6ec8146
  `deviations.sh` (`/usr/bin/awk: Argument list too long`, exit 126), green
  after, with four other `deviations_*` cases.
- Mutations: dropping the squash candidates fails
  `story_worktree_pr_merged_main_moved`; dropping the merge-attribute check
  fails `story_worktree_pr_merge_driver`.
- Final run, once, `TESTS_TRACE=1 TESTS_ONLY=<75 cases>`: every new case plus
  every `story_worktree_*`, `new_story_*`, `git_mode_*`, `deviations_*`,
  `deviation_scan_*`, `trace_check_fails`, `script_conventions`: 71 ok, 3 n/a
  (Linux or Windows only), and no message-trace line for `new-story.sh` or
  `story-worktree.sh`: every fail and usage line in them was printed.
  `trace_check_fails` failed only because `TESTS_TRACE=1` leaks into its
  untraced nested run; alone, without it, it passes.
- shellcheck 0.12.0 on the three changed scripts: only the SC1091 info that
  6ec8146 has too. `tests/script-conventions.sh`: ok.
- Supervise follow-up (workpad section of 2026-12-26): patch-id and gh steps
  dropped. Red on 1f586a6, green after: `story_worktree_pr_whitespace_change`
  and `story_worktree_pr_gh_ignored` (both deleted the unmerged branch before),
  `git_mode_blanks_and_encoding` (new NUL wording). All 49
  `story_worktree_*`, `new_story_*`, `git_mode_*` cases: 47 ok, 2 n/a;
  `trace_check_fails` ok; the supervisor's YAML repro now refuses (exit 1).
- Independent `harness-supervise`: not clean on 1f586a6 (patch-id ignored whitespace, so remove deleted an unmerged branch; gh had no base filter); fixed in b8b7bb4; re-check by the same supervisor clean (attack scripts t1-t4 and the YAML repro refuse; squash, rename and revert-after-squash cases accepted). `human_review → merging` approved by the orchestrator after that clean pass, under the user's go-ahead.
- Orchestrator final pass: Git Bash `validate.sh quick` on 1f586a6 (US-098 first commit, US-099 and the records): 190 passed, 5 n/a; `bash scripts/wsl-gate.sh` on b8b7bb4: 184 passed, 12 n/a; pushed 6ec8146..b8b7bb4; Linux CI run 51903498502: 194 passed, 2 n/a.
