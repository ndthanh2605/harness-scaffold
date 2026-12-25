# US-077 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-077-crlf-quick-check.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-077-crlf-quick-check`

## Plan

- [x] 1. Check the index for CRLF files (`git ls-files --eol`).
- [x] 2. Add `/docs/**/*.md text eol=lf` to the repo-local part of `.gitattributes`.
- [x] 3. Add `case_no_committed_crlf` to `tests/run.sh` and `ALL_CASES`.
- [ ] 4. Run the quick rung (deferred to the final pass).

## Acceptance Criteria

- [x] AC1 case fails on CRLF in the index outside `<ID>-artifacts/` (written, not run)
- [x] AC2 `.gitattributes` docs rule, proven in the case fixture (written, not run)
- [x] AC3 no tracked CRLF file outside the allowlist today (`git ls-files --eol`)

## Validation

- [ ] `bash scripts/validate.sh quick` — verification deferred to the final pass (speed mode)

## Deviations

### D1 — Worktree created directly, not by story-worktree.sh  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-077` creates the worktree.
- Actual / proposed: `git worktree add -b story/US-077-crlf-quick-check ../harness-scaffold.worktrees/US-077-crlf-quick-check main`.
- Crosses invariant: the git-worktree skill contract (start through the script).
- Why: the packet is not on origin before the work, so `story-worktree.sh start` refuses.
- Resolution: ratified by the orchestrator, 2026-12-25.

## Notes

- 2026-12-25: `git ls-files --eol` showed no `i/crlf`; `i/mixed` only in two US-055
  run captures, which keep captured output byte for byte, so they are allowlisted
  instead of normalized. No file needed normalizing.
- Speed mode: no test, shellcheck or validate run in this story.

## Confusions

- 2026-12-25: landed on main by the orchestrator; deferred verification ran in the final `validate.sh quick` pass; packet set to done.
