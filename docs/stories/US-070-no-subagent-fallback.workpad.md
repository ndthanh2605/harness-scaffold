# US-070 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-070-no-subagent-fallback.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-070-no-subagent-fallback@de490fb`

## Plan

- [x] 1. Grep `.claude/skills` for skills that start an agent or rely on a hook
- [x] 2. `harness-supervise`: `## Without Subagents` before `## Output`
- [x] 3. `harness-scout`: `## Without Subagents` before `## Why`
- [x] 4. Gardener `references/ablation.md`: no-fresh-agent paragraph at the end of `## 4. Run`
- [x] 5. `docs/TEST_MATRIX.md` row

## Acceptance Criteria

- [x] AC1 supervise section with `Not independent:` report line
- [x] AC2 scout section
- [x] AC3 ablation paragraph; audit left as is
- [x] AC4 terse, no ids, under budget; matrix row

## Validation

- [ ] `bash scripts/harness-check.sh` and `bash scripts/validate.sh quick` — deferred to the final orchestrator pass (speed mode)

## Deviations

### D1 — Worktree made with plain git, not `story-worktree.sh start`  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-070` creates the worktree (`harness-git-worktree`).
- Actual / proposed: `git worktree add -b story/US-070-no-subagent-fallback ../harness-scaffold.worktrees/US-070-no-subagent-fallback main`.
- Crosses invariant: the git workflow skill contract.
- Why: the packet is not on origin yet, so the script refuses to start.
- Resolution: ratified by the orchestrator on 2026-12-25 (speed mode the human approved).

### D2 — Verification deferred  (status: ratified)
- Planned: `validate.sh quick` before human_review.
- Actual / proposed: no rung, test or check run in this worktree.
- Crosses invariant: the Done Definition's validation step.
- Why: speed mode; one final orchestrator pass verifies all parallel stories.
- Resolution: ratified by the orchestrator on 2026-12-25.

## Notes

- 2026-12-25: intake done inline (normal lane, backlog "Skills Do Not Say How to
  Run Without Subagents or Hooks"). todo → in_progress. Worktree from `main` at de490fb.
- Decided by the orchestrator's go-ahead: the section goes into skills whose own
  steps start an agent (supervise, scout) and into the gardener's ablation
  reference, not the gardener SKILL.md (183 lines; it starts no agent itself).
  `harness-intake` (owned by a sibling story) only points at supervise, so the
  supervise section covers it. The audit reference already reads "If you may start
  a fresh agent" and is left as is.
- Decided by the orchestrator's go-ahead: the supervise report line is
  `Not independent: rerun by <the session that did the work | a new session>`, so
  a reader sees how weak the rerun was.
- in_progress → human_review.

## Confusions
- 2026-12-25: approved and landed by the orchestrator under the human's go-ahead (speed mode: verification deferred to one final pass). human_review → merging → done.
- 2026-12-25: independent supervise (post-landing): pass. AC1-AC3 sections present (supervise 178 lines, scout 72); each added passage 3-4 lines, cites no story or ledger id; harness-check green (skill budget). Close-out commit 9b9b132 touched docs/HARNESS_BACKLOG.md, docs/HARNESS_BACKLOG_ARCHIVE.md, docs/ROADMAP.md, not declared (orchestrator bookkeeping). red-before: n/a (text-only).
