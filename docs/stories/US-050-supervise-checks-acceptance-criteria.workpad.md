# US-050 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-050-supervise-checks-acceptance-criteria.md. -->

**Environment:** `win-gitbash:F:/Projects/harness-scaffold.worktrees/US-050-supervise-checks-acceptance-criteria@0c86ca3`

## Plan

- [ ] 1. Add the acceptance-criteria step to `harness-supervise/SKILL.md`; renumber
  the later steps and their cross-references; ledger feed and report name it.
- [ ] 2. Seed the US-045 fixture in a throwaway clone (scratchpad).
- [ ] 3. Cold start: a fresh agent with only the skill runs the new step on it.
- [ ] 4. `validate.sh quick` with shellcheck; Evidence, TEST_MATRIX row.

## Acceptance Criteria

- [ ] AC1 the step and its three lists
- [ ] AC2 two-section report, L3 rules unchanged
- [ ] AC3 ledger feed
- [ ] AC4 under the rule budget
- [ ] AC5 cold start on the seeded fixture

## Validation

- [ ] `bash scripts/validate.sh quick` (shellcheck on PATH)
- [ ] cold start on the seeded fixture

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

- 2026-12-24: Synced story/US-050-supervise-checks-acceptance-criteria with origin/main. Result: clean (rebased over 0c86ca3). HEAD: 0c86ca3
