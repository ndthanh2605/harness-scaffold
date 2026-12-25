# US-060 Workpad

**Environment:** `win32:F:/Projects/harness-scaffold.worktrees/US-060-pipe-helper@0528399`

## Plan

- [x] Add `run_stdin` to the `tests/run.sh` helpers.
- [x] Move `scout_run`, `scout_run_json`, `case_python_streams_code_page` onto it.
- [x] Add the L0 grep to `.harness/quick`; confirm no false hits.
- [x] TEST_MATRIX row, ledger row to `promoted-L0`.

## Acceptance Criteria

- [x] AC1 `run_stdin` helper
- [x] AC2 three pipe sites moved
- [x] AC3 quick-hook grep, 0 false hits, catches the old sites

## Validation

- [x] Targeted `TESTS_ONLY` run of 11 scout/python cases — passed.
- [x] Grep step against new and old `tests/run.sh` — 0 / 3 hits.
- [x] shellcheck on changed files — clean.
- [ ] `validate.sh quick`, `harness-check.sh` — deferred to the final orchestrator pass (user's speed-mode instruction).

## Deviations

### D1 — Worktree made with plain git  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-060`.
- Actual / proposed: `git worktree add -b story/US-060-pipe-helper ../harness-scaffold.worktrees/US-060-pipe-helper main`.
- Crosses invariant: the worktree workflow contract.
- Why: the packet is not on origin yet, so `story-worktree.sh start` refuses.
- Resolution: ratified by the orchestrator, 2026-12-25.

### D2 — Validation reduced to targeted checks  (status: ratified)
- Planned: `validate.sh quick` before `human_review`.
- Actual / proposed: targeted cases only, then (after a mid-task update) no further checks; full validation in one final orchestrator pass.
- Crosses invariant: the validation gate.
- Why: user's speed-mode request relayed by the orchestrator.
- Resolution: ratified by the orchestrator, 2026-12-25.

## Notes

- 2026-12-25: decided by the orchestrator's go-ahead: feed stdin from a file
  rather than keep the pipe and read `PIPESTATUS`. A file has no writer, so
  the race is gone, not just ignored, and it costs fewer processes.
- 2026-12-25: the grep lives in the repo-local `.harness/quick`, not
  `harness-check.sh`, since `tests/run.sh` is this repo's own suite and
  `harness-check.sh` is being changed by US-063.
- 2026-12-25: not changed: `grep ... | head -1` at the top of
  `case_python_streams_code_page` (writer is grep on a small file, not the
  program under test).
- 2026-12-25: approved and landed by the orchestrator under the human's go-ahead (speed mode: verification deferred to one final pass). human_review → merging → done.
- 2026-12-25: independent supervise (post-landing): clean (one minor: the close-out commit 55a9c3b edits `docs/ROADMAP.md`, `docs/HARNESS_BACKLOG.md` and `docs/HARNESS_BACKLOG_ARCHIVE.md` for this story, which its Declared Files do not list). D1, D2 ratified; the 11 targeted cases (`scout_enrich_*` x10, `python_streams_code_page`) passed with `TESTS_JOBS=1`; shellcheck clean; `harness-check.sh` passed; CI run 51737181687 prints `ok: tests/run.sh feeds harness programs through run_stdin`. red-before: the `.harness/quick` `pipe_re` grep, rerun, hits 3 lines on the pre-story `tests/run.sh` (0528399: 4021, 4028, 4622, as recorded; f7fdeba: 4065, 4072, 4666) and 0 on HEAD. The SIGPIPE race itself is load-dependent and has no deterministic red; `run_stdin` feeds stdin from a file, so no writer process exists.
