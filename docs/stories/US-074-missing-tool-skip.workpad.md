# US-074 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-074-missing-tool-skip.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-074-missing-tool-skip@7d69e72`

## Plan

- [x] 1. `docs/HARNESS.md` **Exit codes**: one statement of the rule; contract list adds
  `harness-doctor.sh`, rung hooks, deviation-scan; `deviations.sh` exits 0 or 2
- [x] 2. `.harness/README.md` and `scripts/validate.sh` header/hint link to the rule
- [x] 3. Five `.harness/*.example`: header block (rule link, skip, make 2→1 mapping),
  "not configured" exits 2; `quick.example` shows the skip pattern
- [x] 4. `.harness/deviation-scan.example`: nothing-scanned exits 1 → 2; `git` missing → `skip:`
- [x] 5. `tests/run.sh`: three new cases, deviation-scan expectations 1 → 2, fixture
  texts in `validate_could_not_run_exit_code` no longer name a missing tool
- [x] 6. `docs/TEST_MATRIX.md` row

## Acceptance Criteria

- [x] AC1 HARNESS.md rule and contract list; README and validate.sh link (written)
- [x] AC2 examples exit 2 unedited; mapping and skip pattern shown (written, not run)
- [x] AC3 deviation-scan exit codes and git skip (written, not run)
- [x] AC4 cases and matrix row (written, not run; red-before deferred)

## Validation

Verification deferred to the final pass (orchestrator instruction, maximum speed):

- [ ] `TESTS_JOBS=1 TESTS_ONLY="validate_unedited_examples validate_hook_maps_tool_exit2 deviation_scan_without_git deviation_scan_rare_messages deviation_scan_main_workpad_base deviation_scan_fallback_base deviation_scan_epic_branch deviation_scan_top_level_shared_id story_worktree_scan_parallel validate_could_not_run_exit_code" bash tests/run.sh` — deferred
- [ ] red-before: the three new cases with `main`'s `.harness/*.example` and
  `.harness/deviation-scan.example` restored (expected: unedited examples exit 1, no
  `make check ||` line, no `skip:` line without git) — deferred
- [ ] `shellcheck .harness/*.example scripts/validate.sh tests/run.sh` (0.12.0) — deferred
- [ ] `bash scripts/harness-check.sh`; full `bash tests/run.sh` (message trace) — deferred

## Deviations

### D1 — Worktree made with plain git, not `story-worktree.sh start`  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-074` creates the worktree (`harness-git-worktree`).
- Actual / proposed: `git worktree add -b story/US-074-missing-tool-skip ../harness-scaffold.worktrees/US-074-missing-tool-skip main`.
- Crosses invariant: the git workflow skill contract.
- Why: the packet is not on origin before work, so the script refuses to start.
- Resolution: ratified by the orchestrator on 2026-12-25.

### D2 — No validation run in this session  (status: ratified)
- Planned: targeted cases with red-before, shellcheck and harness-check before human_review.
- Actual / proposed: nothing run; all verification, red-before included, in one final orchestrator pass.
- Crosses invariant: an AC's proof method (timing of the proof, not its kind).
- Why: the human asked for maximum speed; the orchestrator skipped per-story verification.
- Resolution: ratified by the orchestrator on 2026-12-25.

## Notes

- 2026-12-25: intake inline (normal lane, Phase 14, backlog "Rung Hooks and Shipped
  Scripts Disagree on the Exit-2 Contract", human L3 decision in its Status line).
  todo → in_progress. Worktree from `main` at 7d69e72.
- Judgment: an unedited example is "not configured" → exit 2, matching `validate.sh`'s
  absent hook (both mean nothing was checked).
- Judgment: deviation-scan's "nothing to scan" exits (bad STORY_DIR, no/ambiguous
  packet, several in_progress, bad DEVIATION_MAIN, no diff base) become 2; the
  `— skip.` exits (no docs/stories, no in_progress story, branch without an id) stay 0.
- Judgment: deviation-scan's only tool is `git`; without it the scan prints
  `skip: deviation-scan: git is not installed — ...` and exits 0. Placed right after the
  helpers, outside the packet-discovery block US-075 rewrites; the other changes are
  single-token `exit 1` → `exit 2` edits, to keep that rebase small.
- Judgment: the mapping example uses `make` (exits 2 on a failed recipe). The case
  `validate_hook_maps_tool_exit2` reads the line out of each example, substitutes
  `(exit 2)` for `make check`, and expects the rung to be a finding (exit 1).
- Judgment: `deviation_scan_without_git` runs the scan with `PATH` set to an empty dir
  plus a bash `dirname` stub (the scan's only external command before the git check),
  so no case depends on how a system installs git. Risk for the final pass: on Git Bash
  the stub relies on msys running an extensionless shebang script.
- The rule says a hook whose only output is the `skip:` line opts the rung out; that is
  the existing US-069 behaviour, stated in HARNESS.md, not a change.
- No new message needs a message-list entry: the only new gate message (deviation-scan
  `note "skip: ..."`) is printed by `deviation_scan_without_git`; the validate.sh hint
  is a `HOOK_ERROR` string, not a `fail`/`err`/`cannot_run` line.
- in_progress → human_review.

## Confusions

- 2026-12-25: landed on main by the orchestrator; deferred verification ran in the final `validate.sh quick` pass; packet set to done.
