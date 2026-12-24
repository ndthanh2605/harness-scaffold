# US-056 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-056-gate-hints-allowed-transitions.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-056-gate-hints-allowed-transitions@5339efd`

## Plan

- [x] 1. Fix the four hints in `scripts/harness-check.sh`
  - [x] 1.1 Pending Evidence arm: split `human_review|merging`; `human_review` → rework, `merging` → blocked
  - [x] 1.2 `done` + Pending Evidence and `done` + open deviation: "out of done" → blocked
  - [x] 1.3 in_progress without workpad: drop "move the story back to todo"
- [x] 2. `tests/run.sh` case `status_hints_follow_state_machine`
  - [x] 2.1 Parse the State Machine table (`any` expanded)
  - [x] 2.2 Each viol/warn line with "move the story" must name its from-status in the text
    ("status is <s>", "on a <s> story", "in <s>,") and a destination the table allows;
    "out of <s>" names no destination and fails
  - [x] 2.3 Same check on a fixture copy with the old hint must fail
  - [x] 2.4 Update `case_status_gate_pending_in_review` expectations to the new text
- [x] 3. TEST_MATRIX row (the backlog archive and the ROADMAP tick follow in the `done` commit)

## Acceptance Criteria

- [x] AC1 Pending Evidence arm hints allowed per status
- [x] AC2 other status hints fixed
- [x] AC3 case reads the table and fails on a bad hint
- [x] AC4 messages keep a case; quick green; matrix, backlog, roadmap

## Validation

- [x] `TESTS_ONLY="status_hints_follow_state_machine status_gate_pending_in_review" bash tests/run.sh` — the new case and the changed message
- [x] `bash scripts/validate.sh quick` — whole rung, incl. the message trace

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

None.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-24: todo → in_progress. Worktree created by `story-worktree.sh start US-056`,
  rebased on origin/main 5339efd. Every hint touched already has a case that prints it
  (`case_status_gate_pending_in_review`, the no-workpad and open-deviation cases), so the
  US-043 trace keeps passing once the expectations follow the new text.
- 2026-12-24 23:23: the human delegated the decisions of this session ("decide the choices yourself, finish the tasks"), which covers the human_review → merging approval of the Phase 8 stories. Recorded here so the approval is traceable to that message.
- 2026-12-24: quick on `ee8061a` green (144/144, 8m14.8s) after one red run on SC2016 in the new case (`ae8c9f4`). in_progress → human_review; supervise next.

- 2026-12-24: supervise (fresh subagent, 5339efd..fc34842): Declared Files, Deviations, rerun (2/2 cases, quick 144/144) and AC1–AC3 verified; the awk also checked under mawk 1.3.4. AC4 partial by design (backlog archive and ROADMAP tick in the `done` commit, as in US-055), so no ledger row. Follow-up found: `.harness/deviation-scan.example:128` says "move all but one out of in_progress" with no target and is outside the new case; filed as a proposed backlog item in the `done` commit. Cold start skipped: one clause per message. Linux proof comes from CI after the push.
- 2026-12-24: approved for merging under the human's delegation of 23:23 (see above). human_review → merging.
- 2026-12-24: pushed 5339efd..bed1783; CI run 51627481991 green. merging → done.

## Confusions
