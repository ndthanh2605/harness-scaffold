# US-098 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-098-pr-mode-script-fixes.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-098@6ec8146` (branch `US-098-pr-mode-script-fixes`)

## Plan

- [x] 1 Write the new cases in `tests/run.sh` first; run them red on the 6ec8146 scripts.
- [x] 2 `read_git_mode` (both copies, identical): NUL refusal (UTF-16), UTF-8 BOM strip, trim only around the word.
- [x] 3 `story-worktree.sh`: empty slug is usage; usage names `start <ID> <slug>`.
- [x] 4 `find_branch` reads origin's story branches in PR mode; `start` tracks one; PR mode fetches with `--prune`.
- [x] 5 `pr_merged`: cherry-mark, then gh, then merge-tree against main and the squash candidates, with merge drivers refused; new refusal message.
- [x] 6 `deviations.sh`: the `--ids` list on stdin, not in `DV_IDS`.
- [x] 7 Docs (`scripts/README.md`, `.harness/README.md`), TEST_MATRIX row, packet.

## Acceptance Criteria

- [x] AC1 remote-only story branch — `story_worktree_pr_remote_branch`
- [x] AC2 squash merged, main moved — `story_worktree_pr_merged_main_moved`
- [x] AC3 merge driver — `story_worktree_pr_merge_driver`
- [x] AC4 gh answer — `story_worktree_pr_gh_merged`
- [x] AC5 ff refuses squash — `story_worktree_ff_refuses_squash`
- [x] AC6 git-mode blanks/BOM/UTF-16 + one reader — `git_mode_blanks_and_encoding`, `git_mode_reader_one`
- [x] AC7 empty slug — `story_worktree_empty_slug`
- [x] AC8 many workpads (Linux) — `deviations_many_workpads`

## Validation

Red (scripts at 6ec8146, the new cases in place; `TESTS_ONLY=... bash tests/run.sh`):

- `git_mode_blanks_and_encoding`: `new-story.sh (git-mode 'p\nr'): expected exit 1, got 0`.
- `git_mode_reader_one`: `read_git_mode differs between scripts/new-story.sh and scripts/story-worktree.sh`.
- `story_worktree_empty_slug`: `start US-101 '' (ff): expected exit 2, got 0`.
- `story_worktree_pr_remote_branch`: `start PROJ-7 (pr: branch only on origin): expected exit 0, got 1` (`no packet for PROJ-7 on origin/main and no story branch yet`).
- `story_worktree_pr_merged_main_moved`: `expected exit 0, got 1` (`has changes that are not on origin/main — wait until the host merges`).
- `story_worktree_pr_merge_driver`: `expected exit 1, got 0; output: removed: ... branch story/PROJ-2-drop` (the unmerged branch was deleted: D4 reproduced).
- `story_worktree_pr_gh_merged`: old refusal text (no gh step).
- `story_worktree_pr_mode`: the updated refusal assertion fails on the old text.
- `story_worktree_ff_refuses_squash`: ok (guard of unchanged behaviour).
- `deviations_many_workpads`: n/a on Windows; on WSL Debian (git 2.47.3, mawk), copy of the tree with the 6ec8146 `deviations.sh`: `/usr/bin/awk: Argument list too long`, exit 126.

Green (after the fix):

- The 9 story-worktree/git-mode cases above: `all 9 case(s) passed`.
- WSL Debian: `deviations_many_workpads deviations_locations_and_fields deviations_filter_story deviations_single_awk deviations_empty`: `all 5 case(s) passed`.
- Mutations: candidates dropped → `story_worktree_pr_merged_main_moved` fails; merge-attribute check dropped → `story_worktree_pr_merge_driver` fails (both restored).
- shellcheck 0.12.0 `scripts/story-worktree.sh scripts/new-story.sh scripts/deviations.sh`: only SC1091 (info), present at 6ec8146 too. `bash tests/script-conventions.sh`: ok.
- Final run (once), `TESTS_TRACE=1 TESTS_ONLY=<75 cases>` (every new case,
  every `story_worktree_*`, `new_story_*`, `git_mode_*`, `deviations_*`,
  `deviation_scan_*`, `trace_check_fails`, `script_conventions`): 71 ok, 3 n/a
  (`story_worktree_remove_mount_point`, `story_worktree_remove_mount_fallback`,
  `deviations_many_workpads`), 1 FAIL: `trace_check_fails`, because the
  outer `TESTS_TRACE=1` leaks into its untraced nested run (it unsets
  BASH_ENV but not TESTS_TRACE); rerun alone without TESTS_TRACE: ok. The
  message trace listed no line of `new-story.sh` or `story-worktree.sh` (the
  87 other lines are messages of gate scripts these cases do not run).

## Deviations

None.

## Notes

- 2026-12-26: worktree from main 6ec8146.
- 2026-12-26: decision (read_git_mode): keep two identical copies (each script
  runs standalone; a shared file would need an install-manifest change outside
  the declared files); `git_mode_reader_one` diffs the bodies. new-story.sh now
  calls `read_git_mode .` so the bodies can be identical.
- 2026-12-26: decision (D2/D4): gh is the host's answer, used only to say yes
  (a merged PR whose head is exactly the tip); git alone otherwise. The
  merge-tree check now also tries the commits since the fork point that changed
  every changed path (the squash commit), so a later main change next to the
  story's lines no longer blocks; it refuses when a changed path has a merge
  attribute naming a driver (check-attr reads the same attribute sources as
  merge-tree in the main tree), and runs with `merge.default` emptied. A rebase
  merge is matched by patch-id (`--cherry-mark`), where a merge commit on the
  branch never matches, so its resolution cannot be lost.
- 2026-12-26: decision (D1): local branch wins over origin's of the same name;
  a remote-only branch with another slug is refused naming `origin/story/...`,
  with "rename it on the host" as the fix. PR mode fetches with `--prune` so a
  branch the host deleted after merging is not checked out again.
- 2026-12-26: decision (deviations.sh): stdin + `getline < "/dev/stdin"`, no
  temp file (exec awk leaves no shell to clean one up).

## Supervise follow-up (2026-12-26)

Landed as 1f586a6; an independent supervise pass found it not clean. Fixed on
branch `US-098-fix` (worktree `F:/Projects/harness-scaffold.worktrees/US-098-fix`).

Defects:

- D1 HIGH (regression of "remove never deletes an unmerged branch"):
  `pr_merged` step 1 (`git log --cherry-mark`) matched on patch-id, which
  ignores whitespace. The host took `d: 3` nested under `b:`, the author then
  amended it to top-level, and `remove` deleted the branch (Python indentation
  alike).
- D2 MEDIUM: the gh step (`gh pr list --head <branch> --state merged`, no
  `--base`/`--repo`) counted a stacked PR merged into another story branch, or
  a PR in another repository gh defaults to, as merged.
- Nits: the ff "the packet is now ... already has a branch" message lost
  `run:`; the `$'\001'` record marker in `pr_merged` (bash 3.2 quirk); the NUL
  refusal claimed UTF-16 for any NUL byte.

Decisions (by the orchestrator, under the user's go-ahead):

1. Step 1 (cherry-mark) dropped entirely, with no weaker heuristic in its place.
2. The gh step dropped entirely: a deletion guard takes no "yes" from an
   outside tool or the network. `remove` decides from git alone; when unsure it
   refuses, and the message says how to delete a merged branch by hand.
   `story_worktree_pr_gh_merged` became `story_worktree_pr_gh_ignored`: a fake
   gh saying "merged" does not make remove delete an unmerged branch.
   scripts/README.md, the script header, the packet Harness Delta and the
   TEST_MATRIX row updated (no gh dependency). `.harness/README.md` does not
   mention the merged checks, so it is unchanged.
3. A revert after a squash reads as merged (the change is found in main's
   history), as an ancestor does in ff mode: recorded in the `pr_merged`
   comment, no change.
4. New fixture `story_worktree_pr_whitespace_change` (YAML nesting).
5. Nits fixed: `— run: git branch -m ...` restored for a local branch (6ec8146
   wording; a branch only on origin keeps "rename ... on the host"); the record
   marker is now the printable `@@commit `; the NUL message reads "holds NUL
   bytes (UTF-16? PowerShell 5.1 writes that by default)".

Red (scripts at 1f586a6, new cases in place):

- `story_worktree_pr_gh_ignored`: `expected exit 1, got 0; output: removed: ... branch story/PROJ-2-host`.
- `story_worktree_pr_whitespace_change`: `expected exit 1, got 0; output: removed: ... branch story/PROJ-2-cfg`.
- `git_mode_blanks_and_encoding`: old NUL wording (`so it is UTF-16`).

Green (after):

- `TESTS_ONLY=<all 49 story_worktree_*, new_story_*, git_mode_* cases>`: 47 ok,
  2 n/a (`story_worktree_remove_mount_point`, `story_worktree_remove_mount_fallback`: Windows).
- `TESTS_ONLY=trace_check_fails` (no outer TESTS_TRACE): ok.
- The supervisor's `sv098/run_e2e.sh` repro against the fixed script: remove
  exits 1 with the "cannot tell" refusal; the branch stays.
- shellcheck 0.12.0 on `scripts/story-worktree.sh scripts/new-story.sh`: only
  SC1091 (info, already at 6ec8146). `tests/script-conventions.sh`: ok.
- `deviations.sh` untouched by this follow-up.
