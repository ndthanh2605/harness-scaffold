# US-069 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-069-skip-reason.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-069-skip-reason@de490fb`

## Plan

- [x] 1. `scripts/validate.sh`: one non-blank line `skip` / `skip: <reason>` on exit 0 opts out; show the reason; bare skip adds a `warn:` line; header comment
- [x] 2. `case_validate_skip_reason` in `tests/run.sh` (listed in `ALL_CASES`)
- [x] 3. Docs: `docs/HARNESS.md` Validation Ladder, `.harness/README.md`, four rung `.example` hooks
- [x] 4. `harness-gardener`: Step 2 lists opted-out rungs; report gets `### Skipped rungs`; audit reference bullet
- [x] 5. `docs/TEST_MATRIX.md` row

## Acceptance Criteria

- [x] AC1 reason shown on opt-out
- [x] AC2 bare skip warns, still passes
- [x] AC3 non-zero exit still fails
- [x] AC4 gardener lists skipped rungs
- [x] AC5 docs teach `skip: <reason>`, no repo ids in shipped text
- [x] AC6 case + matrix row

## Validation

- [ ] `TESTS_ONLY="validate_skip_reason validate_skip_nonzero validate_skip_line_counted" bash tests/run.sh` — deferred to the final orchestrator pass (speed mode)
- [ ] `shellcheck -x scripts/validate.sh tests/run.sh` — deferred
- [ ] `bash scripts/harness-check.sh` and `bash scripts/validate.sh quick` — deferred

## Deviations

### D1 — Worktree made with plain git, not `story-worktree.sh start`  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-069` creates the worktree (`harness-git-worktree`).
- Actual: `git worktree add -b story/US-069-skip-reason ../harness-scaffold.worktrees/US-069-skip-reason main`.
- Crosses invariant: the git workflow skill contract.
- Why: the packet is not on origin yet, so the script refuses to start.
- Resolution: ratified by the orchestrator on 2026-12-25 (speed mode the human approved).

### D2 — Verification deferred  (status: ratified)
- Planned: run the case, shellcheck and the quick rung before human_review.
- Actual: nothing was run here; one final orchestrator pass verifies all parallel stories.
- Crosses invariant: the Done Definition's validation step.
- Resolution: ratified by the orchestrator on 2026-12-25 (the human's speed-mode order).

## Notes

- 2026-12-25: intake inline (normal lane, backlog "A Rung Opted Out With `skip` Is
  Never Asked Again"). todo → in_progress. Worktree from `main` at de490fb.
- Decided by the orchestrator's go-ahead: the opt-out test is "exactly one non-blank
  output line, `skip` or `skip:<reason>`". A hook whose only output was one `skip: x`
  check line now reads as a rung opt-out with reason `x` instead of "passed with 1
  skipped check(s)"; both exit 0, and that hook ran nothing else.
- Decided by the orchestrator's go-ahead: a bare `skip` keeps working and only warns
  (consumer hooks must not break); `skip:` with an empty reason counts as bare.
- Decided by the orchestrator's go-ahead: the warn goes through `log`, not `err`, so it
  stays on stdout and the message trace needs no entry; the gardener lists, the human judges.
- `docs/ADOPTION.md` and `docs/templates/seed` do not document the rung opt-out; left as is.
- in_progress → human_review.

## Confusions

None.
- 2026-12-25: approved and landed by the orchestrator under the human's go-ahead (speed mode: verification deferred to one final pass). human_review → merging → done.
- 2026-12-25: independent supervise (post-landing): pass. Reran TESTS_JOBS=1 validate_skip_reason validate_skip_nonzero validate_skip_line_counted (+4 validate cases): 7/7 ok; shellcheck 0.12.0 clean; harness-check green; no story id in shipped text. Close-out commit cacf65b touched docs/HARNESS_BACKLOG.md, docs/HARNESS_BACKLOG_ARCHIVE.md, docs/ROADMAP.md, not declared (orchestrator bookkeeping). red-before: validate_skip_reason FAILs with scripts/validate.sh from 86a4045^ in a scratch worktree at 67e250b (got "passed with 1 skipped check(s)" instead of "opted out by its hook: no browser UI").
