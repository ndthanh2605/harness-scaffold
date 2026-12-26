# US-101 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-101-doctor-optin-by-structure.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/us-101@bf52742`

## Plan

- [x] Read the doctor's skills check: targets are backticked paths in skills.
- [x] Add `doctor_optin_by_structure` to `tests/run.sh`; prove it red at bf52742.
- [x] Replace the hand-kept `case` with the `.harness/` shape rule; drop the
  dead scout exception.
- [x] Run the new and affected cases one at a time, and `harness-check.sh`.
- [x] Packet, TEST_MATRIX row, backlog status.

## Acceptance Criteria

- [x] AC1 `.harness/new-flag` named, not flagged
- [x] AC2 missing `.harness/README.md` still flagged
- [x] AC3 manifest ships no extensionless `.harness/` file (asserted in the case)
- [x] AC4 existing doctor cases and `cdpath_root_lookup` green

## Validation

- [x] `TESTS_ONLY=doctor_optin_by_structure bash tests/run.sh` — red at bf52742
  (`expected no 'new-flag' in output, got: problem: ... names '.harness/new-flag'`), green after
- [x] `TESTS_ONLY=<case> bash tests/run.sh` for `doctor_clean_install`,
  `doctor_lists_problems`, `cdpath_root_lookup`, `doctor_cannot_run`,
  `doctor_drift_cannot_run`, `doctor_drift_from_source`, `packet_listers_agree`,
  `script_conventions`, `script_conventions_more` — all pass;
  `doctor_in_terminal` not applicable here
- [x] `bash scripts/harness-check.sh` — ok, no violations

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

- 2026-12-26: worktree `us-101-doctor-optin` from bf52742 (orchestrated run;
  no pull: the orchestrator fixes the base).
- 2026-12-26: decided by the agent: the rule is by shape (`.harness/<name>`
  with no extension), because the installed doctor cannot read the manifest
  (`install-harness.sh` is not installed downstream). The premise is asserted
  against the manifest in the test case.
- 2026-12-26: decided by the agent: the scout exception is dropped, not
  replaced: no skill names `scripts/scout-hook.sh` or `scripts/scout-enrich.py`
  in backticks, and `doctor_clean_install` (consumer install without
  `--with-scout`) catches one that does.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
