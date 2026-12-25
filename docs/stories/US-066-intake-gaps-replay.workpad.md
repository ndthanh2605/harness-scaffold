# US-066 Workpad

**Environment:** `win32:F:/Projects/harness-scaffold.worktrees/US-066-intake-gaps-replay@0528399`

## Plan

- [x] Add the three sentences to `harness-intake` (Steps 1, 4, 6)
- [x] Cold start on the already-done request
- [x] Replay tasks A and C on LeanGoes-Dict clones with the current overlay
- [x] Record results, packet evidence, matrix row

## Acceptance Criteria

- [x] AC1 three sentences
- [x] AC2 no lane/gate/risk change; 191 lines, no story ID (budget check deferred)
- [x] AC3 cold start: created nothing, facts, one question, report last
- [x] AC4 A and C both normal lane, no second question, owning story reopened

## Validation

- [ ] `bash scripts/validate.sh quick` — deferred: full validation and
  `harness-check.sh` run once in the final orchestrator pass (user's speed mode).

## Deviations

### D1 — Worktree made with plain git  (status: ratified)
- Planned: `scripts/story-worktree.sh start` (needs the packet on origin).
- Actual / proposed: `git worktree add -b story/US-066-intake-gaps-replay ../harness-scaffold.worktrees/US-066-intake-gaps-replay main`.
- Crosses invariant: the git-worktree skill contract.
- Why: the packet was not on origin; parallel stories.
- Resolution: ratified by the orchestrator's go-ahead, 2026-12-25.

### D2 — One run per task, prompts rebuilt  (status: ratified)
- Planned: replay tasks A and C as in US-037.
- Actual / proposed: one Opus run per task (US-037 used Sonnet, 2-4 runs); the
  original prompts were not recorded, so they were rebuilt from the real fixes.
- Crosses invariant: AC4 proof breadth.
- Why: speed mode requested by the user through the orchestrator.
- Resolution: ratified by the orchestrator's go-ahead, 2026-12-25.

## Notes

- 2026-12-25: Worktree created from `main` 0528399 (D1). Status todo -> in_progress.
- 2026-12-25: Placement decided by the orchestrator's go-ahead: already-done as a
  Step 4 bullet, the backlog/code pointer in Step 1, the order sentence at the
  top of Step 6 (proposal before questions, report last).
- 2026-12-25: Replays done; see `US-066-artifacts/results.md`. Status in_progress
  -> human_review. Backlog status, ROADMAP tick and archive move left to the
  orchestrator. Verification deferred to the final orchestrator pass.
- 2026-12-25: approved and landed by the orchestrator under the human's go-ahead (speed mode: verification deferred to one final pass). human_review → merging → done.
- 2026-12-25: independent supervise (post-landing): pass with one finding. AC1/AC2 met (three sentences added, none removed; skill 191 lines; no story id in shipped text; harness-check green). AC3/AC4 evidence supports the stated conclusions only provisionally (one Opus run per task, prompts rebuilt, copy not fully blind; all disclosed and ratified in D2). Finding: the five gaps the cold start found (no report form for the already-done path; whether its question is an open decision; empty proposal slot; ambiguous "the installer"; stale "the `pull` skill" at .claude/skills/harness-intake/SKILL.md:161) are listed in results.md "for a later story" but were not filed in docs/HARNESS_BACKLOG.md. red-before: n/a (text-only).
