# US-061 Workpad

**Environment:** `windows:F:/Projects/harness-scaffold.worktrees/US-061-evidence-check-git-dir@0528399`

## Plan

- [x] Add the `tests/run.sh` case and prove it red.
- [x] `ev_git` reuses `hook_git`; `--relative` on the two name-only lists.
- [x] Packet, workpad, matrix row.

## Acceptance Criteria

- [x] `ev_git` has the environment of `hook_git`.
- [x] Changed-file lists are relative to the harness folder.
- [x] `evidence_stale_hook_subfolder` red before, green after.

## Validation

- [x] Red before (unchanged `harness-check.sh`): `TESTS_ONLY=evidence_stale_hook_subfolder bash tests/run.sh` failed at "harness-check (subfolder of a linked worktree)" with `ok: harness-check passed` and no warning.
- [x] Red with only `--relative` added: failed at "git commit (pre-commit hook of a linked worktree)" — the `GIT_DIR` half is needed on its own.
- [x] Green after both: the new case plus `evidence_stale_warns`, `evidence_stale_silent`, `evidence_stale_other_story`, `evidence_stale_bundle_and_quick`, `harness_check_hook_precommit` — all 6 passed (TESTS_JOBS=2).
- [ ] shellcheck, `harness-check.sh`, full `validate.sh quick`: verification deferred to the final orchestrator pass (orchestrator's speed-mode instruction).

## Deviations

### D1 — Worktree made with plain git  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-061`.
- Actual / proposed: `git worktree add -b story/US-061-evidence-check-git-dir ../harness-scaffold.worktrees/US-061-evidence-check-git-dir main`.
- Crosses invariant: the git-worktree workflow contract.
- Why: the packet is not on origin yet, so the script would refuse.
- Resolution: ratified by the orchestrator, 2026-12-25.

### D2 — `--relative` added beyond the backlog's suggestion  (status: ratified)
- Planned: only give `ev_git` the environment of `hook_git`.
- Actual / proposed: also pass `--relative` to `git diff --name-only` and `git log --name-only` in the evidence check.
- Crosses invariant: the backlog item's scope.
- Why: a reproduction showed the check is blind in any subfolder, hook or not: git prints those lists from the top of the repository (`app/src/a.py`), so they never match the declared `src/a.py`. With only the `GIT_DIR` fix the new case stays red.
- Resolution: decided by the orchestrator's go-ahead, 2026-12-25.

## Notes

- 2026-12-25: worktree from main at 0528399. US-063 (other session) also edits `scripts/harness-check.sh`; the edit here is kept to the `ev_git` line, its comment, and two `--relative` flags.
- 2026-12-25: `ls-files --others` already prints paths from the current folder; the `TEST_MATRIX.md` diffs are limited by pathspec and their awk reads only `+`/`-` rows, so they needed no change.
- 2026-12-25: approved and landed by the orchestrator under the human's go-ahead (speed mode: verification deferred to one final pass). human_review → merging → done.
- 2026-12-25: independent supervise (post-landing): clean (minor: the code commit e9fbe76 has no story ID in its message, so `git log --grep=US-061` finds only the close-out 55a9c3b, which also edits `docs/ROADMAP.md`, `docs/HARNESS_BACKLOG.md` and `docs/HARNESS_BACKLOG_ARCHIVE.md`, not in Declared Files). D1, D2 ratified; the 6 Validation cases passed with `TESTS_JOBS=1`; shellcheck clean; `harness-check.sh` passed. red-before reproduced in a scratch worktree at 67e250b: with e9fbe76's `harness-check.sh` hunks reverted, `evidence_stale_hook_subfolder` fails at "harness-check (subfolder of a linked worktree)" with `ok: harness-check passed`; with only `--relative` kept (old `ev_git`), it fails at "git commit (pre-commit hook of a linked worktree)". Both match the workpad record.
