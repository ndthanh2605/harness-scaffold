# US-045 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-045-evidence-before-review.md. -->

**Environment:** `win-gitbash:F:/Projects/harness-scaffold.worktrees/US-045-evidence-before-review@c4ed621`

## Plan

- [x] 1. Red: case `status_gate_pending_in_review` in `tests/run.sh` (human_review,
  merging, high-risk execplan, fenced Pending, the four earlier states, real Evidence).
- [x] 2. Green: `harness-check.sh` reads the existing `pk_pending` fact for
  `human_review` and `merging` too, with its own message; the `done` message unchanged.
- [x] 3. `docs/HARNESS.md` gate `in_progress → human_review` names the Evidence rule.
- [x] 4. Mutations on copies; `validate.sh quick` with shellcheck.

## Acceptance Criteria

- [x] AC1: human_review / merging packet and execplan with Pending Evidence fail with
  one `FAIL:` line naming file and status (case asserts the full human_review message).
- [x] AC2: todo, in_progress, rework, blocked pass; fenced Pending passes; the done
  cases `status_gate_pending_evidence` / `_spellings` still pass word for word.
- [x] AC3: `docs/HARNESS.md` State Machine row updated.
- [x] AC4: new message covered by the case; quick run message trace clean; this
  repo's 45 packets pass.

## Validation

- [x] Red on the base: `TESTS_ONLY=status_gate_pending_in_review bash tests/run.sh` →
  1 of 1 failed ("expected exit 1, got 0", 4 packets passed).
- [x] Green: the new case plus `status_gate_pending_evidence`, `status_gate_pending_spellings`.
- [x] Mutations (copies, each checked applied with `cmp`), all caught: M1 drop
  human_review, M2 drop merging, M3 add in_progress, M4 add rework, M5 review gets
  the done message, M6 change the hint, M7 drop the Pending guard.
- [x] `bash scripts/validate.sh quick` with shellcheck 0.12.0 on Git Bash: 117 passed,
  9 n/a (`scout_enrich_*`, tree-sitter-language-pack not installed), shellcheck
  clean, message trace clean.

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

- 2026-12-23: the human approved the proposal in chat ("duyet theo de xuat cua b"):
  extend the US-019 Pending-Evidence rule to human_review. `merging` is included
  because it sits between human_review and done, where the rule already held.
- 2026-12-23: the template's placeholder Evidence line ("Add commands, reports…")
  is not flagged; only a "Pending" line is, as the [INVARIANT] on the detector says.
- 2026-12-23: harness-supervise (fresh agent): claim holds; one finding, the
  Platform row (Linux CI) has no Evidence line because the branch is not pushed;
  recorded at merging as for US-044, not a ledger recurrence. Wording note fixed
  in `173b5fc`.
- 2026-12-23: the human approved the merge in chat ("duyet"); status → merging.
