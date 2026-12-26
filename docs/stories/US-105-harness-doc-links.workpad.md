# US-105 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-105-harness-doc-links.md. -->

**Environment:** `win10:F:/Projects/harness-scaffold.worktrees/us-105@2a1e8b5`

## Plan

- [x] 1 Move the full `harness-check.sh` check list into `scripts/README.md` (from the script).
- [x] 2 Shorten the L0/L1 bullets and the Validation Ladder of `docs/HARNESS.md`, with links.
- [x] 3 Move the hook-author exit-code detail into `.harness/README.md` → Writing a hook: exit codes.
- [x] 4 Point the Plan Deviation Protocol at `RECORD_FILES` instead of copying the list.
- [x] 5 Append the `docs/TEST_MATRIX.md` row.

## Acceptance Criteria

- [x] AC1 L0/L1 bullets short, linked; full check list in `scripts/README.md`.
- [x] AC2 exit-code contract kept; detail in `.harness/README.md`.
- [x] AC3 `RECORD_FILES` pointer.
- [x] AC4 link targets kept; State Machine, Stop Conditions, workpad, Task Loop untouched.

## Validation

- [ ] `bash scripts/validate.sh quick` — deferred to the orchestrator's final pass (speed mode)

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

- 2026-12-26: worktree `F:/Projects/harness-scaffold.worktrees/us-105`, branch
  `us-105-harness-doc-links` from 2a1e8b5. Lane normal. Reduced scope (human,
  2026-12-26): docs half only; the rung examples already exit 2 on "not
  configured", so `.harness/*.example` is not touched.
- Decided by the orchestrator's delegate: the exit-code contract sentence stays
  in `HARNESS.md` (the `.harness/*.example` headers and `deviation-scan.example`
  link to "docs/HARNESS.md, Exit codes" and cannot be edited here), and only the
  hook-author detail (what is exit 2, `make` mapping, `make -n`) moves.
- Decided by the orchestrator's delegate: `scripts/README.md` is rebuilt from
  `scripts/harness-check.sh` (the truth), adding what both copies lacked: one
  packet per story ID, `## Status`/`## Acceptance Criteria`, `Pending` Evidence
  on `human_review`/`merging`, untracked-by-manifest scripts, the ADOPTION seeds
  block, the matrix shape, the rule budget warnings.
- Decided by the orchestrator's delegate: the auto-lane check 2 in the State
  Machine keeps its one-line summary of deviation-scan (it is a gate condition,
  not a restatement of the rules).
- Decided by the orchestrator's delegate: no new test case. A test that HARNESS.md
  lacks a given phrase would pin prose; nothing cheap guards the intent.
- Tests that read `docs/HARNESS.md` text: `harness-check.sh` (decision record
  references, State Machine hint), `tests/run.sh` case
  `status_hints_follow_state_machine` (State Machine table, unchanged), the
  install/update cases (whole file, no prose). None pinned the removed prose.
- Speed mode: nothing was run; verification deferred to the final pass.
