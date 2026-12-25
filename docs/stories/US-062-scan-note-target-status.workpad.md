# US-062 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-062-scan-note-target-status.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-062-scan-note-target-status@0528399`

## Plan

- [x] 1. Widen `status_hint_errors` / `case_status_hints_follow_state_machine` in `tests/run.sh`
  - [x] 1.1 Take the table plus any number of files; name the file in each output line
  - [x] 1.2 Scan `note` and `log` lines too; add the phrases "move all but one (back) to",
    "set Status to", "<n> stories are <s>", and "status is <s>" without the trailing "but"
  - [x] 1.3 Run it before the fix: red on both old messages
  - [x] 1.4 Put each old message back in a copy and expect the failure
- [x] 2. `.harness/deviation-scan.example`: "Move all but one to blocked"
- [x] 3. `scripts/new-story.sh`: name `todo` next to "Set Status to in_progress"
- [x] 4. `docs/TEST_MATRIX.md` row

## Acceptance Criteria

- [x] AC1 deviation-scan note names `blocked`
- [x] AC2 new-story line names `todo`
- [x] AC3 widened case, red before the fix, green after, old text caught
- [x] AC4 messages keep a case; matrix row

## Validation

- [x] `TESTS_ONLY="status_hints_follow_state_machine" TESTS_JOBS=2 bash tests/run.sh` before the fix — FAIL on deviation-scan line 128 and new-story line 87
- [x] `TESTS_ONLY="status_hints_follow_state_machine status_gate_pending_in_review deviation_scan_main_workpad_base" TESTS_JOBS=2 bash tests/run.sh` after the fix — 3/3
- [x] `shellcheck -x tests/run.sh scripts/new-story.sh .harness/deviation-scan.example` — clean
- [ ] `bash scripts/harness-check.sh` and `bash scripts/validate.sh quick` — verification deferred to the final orchestrator pass (speed mode)

## Deviations

### D1 — Worktree made with plain git, not `story-worktree.sh start`  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-062` creates the worktree (`harness-git-worktree`).
- Actual / proposed: `git worktree add -b story/US-062-scan-note-target-status ../harness-scaffold.worktrees/US-062-scan-note-target-status main`.
- Crosses invariant: the git workflow skill contract.
- Why: the packet is not on origin yet, so the script refuses to start.
- Resolution: ratified by the orchestrator on 2026-12-25 (speed mode the human approved).

## Notes

- 2026-12-25: intake done inline (normal lane, Phase 9 item, backlog "A Deviation-Scan
  Note Names No Target Status"). todo → in_progress. Worktree from `main` at 0528399.
- Decided by the orchestrator's go-ahead: the target is `blocked` (the backlog's
  suggestion; `human_review` is also allowed but would claim the work is ready). For
  new-story.sh, the line names the from-status as "its status is todo" so the checker's
  from-status rule applies to it like the others; no per-file default status.
- The new-story high-risk line ("set Status when work starts") names no target and is
  out of the checker's phrase forms; left as is.
- Message trace keys on line numbers; neither changed line moved, and
  `deviation_scan_main_workpad_base` still prints the note ("2 stories are in_progress").
- Full validation is deferred to one final orchestrator pass; only targeted cases ran here.
- in_progress → human_review.

- 2026-12-25: independent supervise (post-landing): findings. This packet and workpad were committed with CRLF in bf18a28 (`git ls-files --eol`: `i/crlf`, the only CRLF files in the repo; ledger `crlf-committed-from-windows-edit`); this line keeps CRLF so the file stays consistent until it is normalized. Minor: the close-out 55a9c3b edits `docs/ROADMAP.md`, `docs/HARNESS_BACKLOG.md` and `docs/HARNESS_BACKLOG_ARCHIVE.md`, not in Declared Files. Otherwise verified: D1 ratified; `status_hints_follow_state_machine`, `status_gate_pending_in_review`, `deviation_scan_main_workpad_base` passed with `TESTS_JOBS=1`; shellcheck clean; `harness-check.sh` passed; `in_progress -> blocked` is allowed (`any -> blocked`). red-before reproduced in a scratch worktree at 67e250b: with bf18a28's two message lines reverted, `status_hints_follow_state_machine` fails with "deviation-scan.example: line 138: the hint names no status to move to" and "new-story.sh: line 87: the hint does not name the status it fires on" (the record says line 128; the file has since grown by 10 lines).

## Confusions
- 2026-12-25: approved and landed by the orchestrator under the human's go-ahead (speed mode: verification deferred to one final pass). human_review → merging → done.
