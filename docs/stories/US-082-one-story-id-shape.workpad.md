# US-082 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-082-one-story-id-shape.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/US-082@04aa608`

## Plan

- [x] 1 `list-packets.sh`: epic folders `^E[0-9]+-` (glob widened to `E[0-9]*-*`,
  `keep()` filters by the regex).
- [x] 2 `harness-check.sh`: `STORY_ID_RE` for `story_id()`, `check_claim`, and the
  evidence check's normal-packet test in `ev_declared`.
- [x] 3 Docs that stated two-digit epics.
- [x] 4 Tests: adjust `packet_listers_agree` and `deviation_scan_epic_branch`; add
  `status_gate_claim_any_id_shape` and `evidence_stale_any_id_shape`.

## Acceptance Criteria

- [ ] AC1–AC5 written; verified in the orchestrator's final pass.

## Validation

- [ ] `bash scripts/validate.sh quick` — deferred to one final orchestrator pass
  (speed mode); in particular `TESTS_ONLY="packet_listers_agree
  deviation_scan_epic_branch status_gate_claim_any_id_shape
  evidence_stale_any_id_shape" bash tests/run.sh`.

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

- 2026-12-25: worktree from `main` at 04aa608. Speed mode: no tests or checks
  run here; verification is deferred to one final orchestrator pass.
- Decision (orchestrator): one shared epic rule `E[0-9]+-*`, not a `warn:` for
  unlisted packet-shaped files.
- Decision: `check_claim` takes an ID only when no letter, digit or `_` precedes
  it, so `fix/BUG-012` and `(BUG-012,` name BUG-012; `xBUG-012` is read as the ID
  `xBUG-012`, which has no packet, so it names nothing.
- Decision: the evidence check's Declared Files reader (`ev_declared`) told a
  normal packet from a bundle document by a `US-` prefix, so a `BUG-` packet's
  files were filed under `docs/stories/execplan.md`; it now uses the same ID
  shape. Same ID-shape logic, so in scope; proved by
  `evidence_stale_any_id_shape`.
- Decision: the new packets in `packet_listers_agree` use IDs other than US-001
  (US-003/4/5), so the `story-worktree.sh start US-001` ambiguity message stays
  as it was; `Edrafts` and `E1x-bad` take the place of the old skipped epics.
- Left alone: `story_cite_re` (US-<n> citations in shipped files) is about this
  repository's own ID prefix, not the packet ID shape.
- Close-out 2026-12-25, decided by the orchestrator: status `done`. Verified in one final `validate.sh quick` pass after all Phase 16 stories landed.
