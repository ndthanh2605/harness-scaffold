# US-031 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in
     overview.md, design.md, execplan.md and validation.md. -->

**Environment:** `<host>:<abs-workdir>@<short-sha>`

## Plan

- [ ] 1. Commit the packet (`todo`); human approves the plan.
- [ ] 2. Cases in `tests/run.sh` (red).
- [ ] 3. `scripts/story-worktree.sh` (green); shellcheck clean.
- [ ] 4. Mutations M1–M10.
- [ ] 5. Skills (`harness-git-worktree`, pull, push, intake step 7), `docs/HARNESS.md`,
      `CLAUDE.md`, templates, `scripts/README.md`, manifest, ADR-0010, ADR-0009 note.
- [ ] 6. AC5 rehearsal in a temp clone.
- [ ] 7. `validate.sh quick`; TEST_MATRIX row; supervise (fresh agent); human_review.

## Acceptance Criteria

- [ ] AC1 start creates, idempotent
- [ ] AC2 epic branch; parallel scan resolves each packet
- [ ] AC3 start errors
- [ ] AC4 remove refuses unlanded/dirty, removes landed, skip
- [ ] AC5 rehearsal, linear history
- [ ] AC6 mutations killed
- [ ] AC7 docs agree; quick gate green; CI green
- [ ] AC8 supervise

## Validation

- [ ] `TESTS_ONLY=story_worktree bash tests/run.sh` — AC1–AC4
- [ ] `bash scripts/validate.sh quick` — full gate, manifest agreement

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

- 2026-12-14: Packet written at intake. Human chose: branch + ff-only land,
  bash deviation log for US-032, worktree story first.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
