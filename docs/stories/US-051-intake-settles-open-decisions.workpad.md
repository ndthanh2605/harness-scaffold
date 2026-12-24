# US-051 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-051-intake-settles-open-decisions.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-051-intake-settles-open-decisions@0c86ca3`

## Plan

- [x] 1. AC5: search past workpads for a rework traced to an unsettled decision.
- [ ] 2. Step 4 sub-steps and one Step 6 report line in `harness-intake`.
- [ ] 3. AC4 cold start: two fresh agents, two ambiguous requests, throwaway copy.
- [ ] 4. Gate: `validate.sh quick` with shellcheck, deviation scan.
- [ ] 5. Evidence, TEST_MATRIX row, `human_review`.

## Acceptance Criteria

- [ ] AC1 Step 4 settles open decisions
- [ ] AC2 no lane, gate or risk rule changed
- [ ] AC3 within rule budget, no repo-only citation
- [ ] AC4 cold start on two requests
- [x] AC5 rework search recorded

## Validation

- [ ] `TESTS_JOBS=4 bash scripts/validate.sh quick` with shellcheck on `PATH` — whole gate
- [ ] `bash .harness/deviation-scan.example` — markers and undeclared files
- [ ] AC4 cold start by fresh agents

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

- 2026-12-24: Sync (harness-git-pull): branch created at `c2eaded`, no upstream;
  `origin/main` was `0c86ca3` (one test fix), fast-forwarded. HEAD `0c86ca3`.
- 2026-12-24: Intake: normal lane, 1 flag (Existing behavior), no hard gate.
  Status todo → in_progress. Scope given by the orchestrator from the backlog item.
- 2026-12-24: AC5 search. 48 workpads; `rework` appears in five (US-006, US-021,
  US-038, US-042, US-045). One traces to an unsettled decision: US-042. Its
  packet left open whether the hook's integration proof is done now or deferred
  to the installer story, and whether shipping is in the Product Contract. The
  agent took "deferred" without asking; `harness-supervise` rejected the story at
  `human_review` (circular proof), and the human chose "prove now" and narrowed
  the contract at the rework gate (workpad D2 and Notes 2026-12-22): a rework
  round plus 17 fixtures and four files added to Declared Files. The other four
  are code defects or wording (US-006 CRLF fix, US-038 mutations, US-045 status
  list, US-021 a ledger row). Searched with `grep -il rework` and
  `grep -i "assum|human chose|human decided|defer"` over `docs/stories/*.workpad.md`;
  only workpads were read, not commit history.
