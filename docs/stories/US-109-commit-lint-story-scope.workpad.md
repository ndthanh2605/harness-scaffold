# US-109 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-109-commit-lint-story-scope.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/US-109@357bd75`

## Plan

- [x] Add `commit_lint_story_scope` and `commit_lint_story_scope_off_branch` to `tests/run.sh` (and `ALL_CASES`); run them red on the unchanged script
- [x] Run the existing `commit_lint_*` cases outside any repository (`lint` cds into `$WORK`), so the suite still passes when it runs on a story branch
- [x] Add the story-scope rule to `scripts/commit-lint.sh`; update its header, `scripts/README.md` and `harness-git-commit` step 5
- [x] Targeted cases, `TESTS_TRACE=1`, shellcheck; matrix row

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — epic branches accept only `<epic>-<ID>`  (status: ratified)
- Planned: AC3 accepted `E07-US-901` and a bare `US-901` on `story/E07-US-901-demo`.
- Actual / proposed: on an epic branch only `<epic>-<ID>` names the story; a bare ID fails and the message names `type(E07-US-901): summary`. AC3, the tests, `scripts/README.md` and `harness-git-commit` step 5 changed with it.
- Crosses invariant: AC3's proof (an acceptance criterion).
- Why: the independent supervise found that deviation-scan resolves a bare ID without the epic (`.harness/deviation-scan.example`, `resolve()`), so with the ID in two epics it notes "matches several packets ... Its files are not checked" and the commit slips Check 3, the gap this story closes.
- Resolution: ratified by the orchestrator on 2026-12-28 (decided by the orchestrator).

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-28: Started from `357bd75` on `story/US-109-commit-lint-story-scope`. Lane: normal (approved by the human via the orchestrator).
- 2026-12-28: Red before the change (`TESTS_ONLY="commit_lint_story_scope commit_lint_story_scope_off_branch commit_lint_valid commit_lint_type commit_lint_length commit_lint_why commit_lint_usage" bash tests/run.sh` on the unchanged script):
  `FAIL: commit_lint_story_scope: commit-lint (story branch, no scope): expected exit 1, got 0; output: ok: commit-lint: message passes.` (the other six cases ok).
- 2026-12-28: Green after the change: the same cases plus `story_id_shape_one`, all 8 passed. `TESTS_TRACE=1` on them reports no `scripts/commit-lint.sh` message untraced (the other problems it lists belong to scripts these cases do not run). `shellcheck scripts/commit-lint.sh tests/run.sh` clean. Edge probes by hand: scopes `,`, ` `, `()` and `US-1,` on `story/US-1-x` fail or pass as expected, no unbound-variable crash.
- Decision (decided by the implementer): no exemption for commits that touch only records (packet, workpad, matrix) on a story branch. They belong to the story and deviation-scan reads them by scope, so they carry the ID like any other commit.
- Decision (decided by the implementer): the shapes are written letter for letter, as `story-worktree.sh`, `deviations.sh` and `.harness/deviation-scan.example` do, not sourced from `scripts/list-packets.sh`. commit-lint runs in a consumer repository from any folder; sourcing would tie it to finding that file, and `story_id_shape_one` already fails on any spelling that drifts. `scripts/list-packets.sh` is untouched.
- Decision (decided by the implementer): the branch is read with `git symbolic-ref --short -q HEAD` in the current folder (the repository being committed); an unborn branch counts, a detached HEAD or no git means no story. A `story/` branch whose name holds no ID is skipped, as deviation-scan skips it.
- Decision (decided by the implementer; superseded by D1 for epic branches): a scope token matches the branch's ID, or `<epic>-<ID>` when the branch names an epic, in any letter case (deviation-scan upper-cases scope tokens too). On a branch with no epic an `E07-<ID>` token is refused: deviation-scan would resolve it to a different packet.
- Decision (decided by the implementer): the scope rule runs even when the type rule fails, so one run lists every failure.
- 2026-12-28: Committed `5fc79ec`; status done with Evidence. The orchestrator landed it on main as `d9e943b` (the rebase orphaned `5fc79ec`; citations now name `d9e943b`).

## Supervise fix

- 2026-12-28: Rebased onto main `83042e1` (the story's commits are `d9e943b`, `847d181` there). Fixes from the independent supervise, each decided by the orchestrator:
  1. Epic branch: only `<epic>-<ID>` names the story (D1).
  2. Branch parser: the ID has no end anchor, as deviation-scan reads the branch (`story/US-901x-demo` is US-901).
  3. Evidence and workpad cited the orphaned `5fc79ec`; now `d9e943b`.
  4. Scope items are trimmed of `[[:space:]]` (tabs too), as deviation-scan's `trim()`.
  5. A "no git on PATH" check for the off-branch clause.
  6. `TYPE_RE` accepts the breaking `!` after the type or the scope (pre-existing gap, fixed here).
- Red before the fix (on `83042e1`'s commit-lint, `TESTS_ONLY="commit_lint_story_scope commit_lint_story_scope_off_branch commit_lint_breaking_marker commit_lint_epic_scope_scan commit_lint_valid commit_lint_type commit_lint_length commit_lint_why commit_lint_usage story_id_shape_one deviation_scan_declared_files deviation_scan_without_git"`):
  - `FAIL: commit_lint_story_scope: commit-lint (branch story/US-901x-demo, no scope): expected exit 1, got 0; output: ok: commit-lint: message passes.`
  - `FAIL: commit_lint_breaking_marker: commit-lint (breaking marker after the scope): expected exit 0, got 1; output: FAIL: subject 'feat(x)!: y' is not 'type(scope): summary' ...`
  - `FAIL: commit_lint_epic_scope_scan: commit-lint (bare ID on the scan's epic branch): expected exit 1, got 0` (deviation-scan on the same fixture printed "US-901 (named by ...) matches several packets").
  - The later checks of `commit_lint_story_scope` (behind its first failure) probed by hand on the old script: `docs(US-900,<tab>US-901 ): y` rc 1 (want 0), `feat(US-901)!: y` rc 1 (want 0), bare `feat(US-901): y` on `story/E07-US-901-demo` rc 0 (want 1).
  - The no-git check (item 5) passed on arrival: it covers behaviour that already held; no red is possible without breaking the script.
- Green after `a73c259`: all 12 cases passed; `TESTS_TRACE=1` on them reports nothing for `scripts/commit-lint.sh`; `shellcheck scripts/commit-lint.sh tests/run.sh` clean.
- Decision (decided by the orchestrator): items 1 to 6 above, and the ledger rows `lint-accepts-unresolvable-scope` (new), `story-id-shape-duplicated` (+1) and `rebase-orphans-cited-sha` (+1, now `proposed`).

## Confusions

<!-- only include when something was genuinely unclear during execution -->
