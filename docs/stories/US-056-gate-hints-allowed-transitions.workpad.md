# US-056 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-056-gate-hints-allowed-transitions.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-056-gate-hints-allowed-transitions@5339efd`

## Plan

- [ ] 1. Fix the four hints in `scripts/harness-check.sh`
  - [ ] 1.1 Pending Evidence arm: split `human_review|merging`; `human_review` → rework, `merging` → blocked
  - [ ] 1.2 `done` + Pending Evidence and `done` + open deviation: "out of done" → blocked
  - [ ] 1.3 in_progress without workpad: drop "move the story back to todo"
- [ ] 2. `tests/run.sh` case `status_hints_follow_state_machine`
  - [ ] 2.1 Parse the State Machine table (`any` expanded)
  - [ ] 2.2 Each viol/warn line with "move the story" must name its from-status in the text
    ("status is <s>", "on a <s> story", "in <s>,") and a destination the table allows;
    "out of <s>" names no destination and fails
  - [ ] 2.3 Same check on a fixture copy with the old hint must fail
  - [ ] 2.4 Update `case_status_gate_pending_in_review` expectations to the new text
- [ ] 3. Close-out docs: TEST_MATRIX row, backlog archive, ROADMAP tick (done commit)

## Acceptance Criteria

- [ ] AC1 Pending Evidence arm hints allowed per status
- [ ] AC2 other status hints fixed
- [ ] AC3 case reads the table and fails on a bad hint
- [ ] AC4 messages keep a case; quick green; matrix, backlog, roadmap

## Validation

- [ ] `TESTS_ONLY="status_hints_follow_state_machine status_gate_pending_in_review" bash tests/run.sh` — the new case and the changed message
- [ ] `bash scripts/validate.sh quick` — whole rung, incl. the message trace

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

## Confusions
