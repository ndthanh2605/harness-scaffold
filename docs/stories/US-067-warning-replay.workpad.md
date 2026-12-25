# US-067 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-067-warning-replay.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-067-warning-replay@0528399`

## Plan

- [x] 1. Packet with the score fixed and committed before any run (`939f6dd`)
- [x] 2. Fixture script; `warn: evidence:` shown by `validate.sh quick` in both arms before the runs
- [x] 3. One run per arm, `claude -p --model opus` in a throwaway copy
- [x] 4. Score, recommendation, matrix row

## Acceptance Criteria

- [x] AC1 score committed before the first run
- [x] AC2 two runs, one per arm
- [x] AC3 prompt, reports, scores under `docs/stories/US-067-artifacts/`
- [x] AC4 provisional recommendation
- [x] AC5 `CLAUDE.md` untouched

## Validation

- [x] fixture: `bash scripts/validate.sh quick` in a `with` and a `without` copy ends with the
  `warn: evidence:` line for US-001; `diff -r` between arms: only the two lines of `CLAUDE.md`
- [ ] `bash scripts/harness-check.sh` and full validation: deferred to the final orchestrator
  pass (orchestrator speed go-ahead: skip every verify step)

## Deviations

### D1 — Worktree made with plain `git worktree add`  (status: ratified)
- Planned: `scripts/story-worktree.sh start`.
- Actual / proposed: `git worktree add -b story/US-067-warning-replay` from local `main`.
- Crosses invariant: the git workflow contract (`harness-git-worktree`).
- Why: the packet is not on origin; `story-worktree.sh start` needs a pushed packet (as US-037, US-038).
- Resolution: ratified by the orchestrator's go-ahead, 2026-12-25.

### D2 — Two runs instead of four; `claude -p` instead of Agent-tool subagents  (status: ratified)
- Planned: up to four replays by Agent-tool subagents.
- Actual / proposed: one run per arm, each a separate `claude -p --model opus` process started
  inside its own copy.
- Crosses invariant: AC2 run count; the runner.
- Why: the orchestrator cut runs to the minimum for speed. A subagent inherits this session's
  project `CLAUDE.md` (the real one, with step 6 intact), which would leak the questions into the
  `without` arm; a process started in the copy loads only the copy's `CLAUDE.md`. The user's
  global instructions load in both arms alike.
- Resolution: ratified by the orchestrator's go-ahead, 2026-12-25 (decided by the orchestrator's
  go-ahead).

## Notes

- 2026-12-25: HEAD 0528399. Worktree from local `main` (D1). Scope decided by the orchestrator's
  go-ahead: replay evidence and a recommendation only; no question is deleted.
- 2026-12-25: Fixture built by `docs/stories/US-067-artifacts/build-fixture.sh`; score committed
  in `939f6dd` before the runs. Runs cut to one per arm (D2).
- 2026-12-25: Both runs 6/6, no difference between arms; the `without` run named the warning.
  Scores in `docs/stories/US-067-artifacts/runs.md`. Recommendation in the packet.
- 2026-12-25: Verification deferred to the final orchestrator pass (speed go-ahead). in_progress → human_review.

## Confusions

None.
- 2026-12-25: approved and landed by the orchestrator under the human's go-ahead (speed mode: verification deferred to one final pass). human_review → merging → done.
- 2026-12-25: independent supervise (post-landing): pass with one finding. Score table unchanged between 939f6dd and e6ea68b (AC1 holds on main); runs.md reports both runs; the provisional recommendation and its stated limits follow from the 6/6 vs 6/6 result. Finding: packet Evidence cites 898e97c, a pre-rebase commit not reachable from main; the commit on main is 939f6dd. CLAUDE.md step 6 deletion (f6f0da6) is the human's later decision and left no stale copy of the two questions in shipped text. red-before: n/a (text-only).
