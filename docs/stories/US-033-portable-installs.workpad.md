# US-033 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-033-portable-installs.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-033-portable-installs@0fb7713`

## Plan

- [ ] 1. Failing cases in `tests/run.sh`: block in every mode, merge of an
  existing file, exec-bit check, `validate.sh` message, commit/clone round trip.
- [ ] 2. `install-harness.sh`: collect the `*.sh` targets in the manifest loop,
  then write or replace the block in `.gitattributes` (AC1, AC2, AC3).
- [ ] 3. `.gitattributes` of this repo, kept equal to the installer's block by
  a case.
- [ ] 4. `harness-check.sh` exec-bit check (AC5), `validate.sh` message (AC6).
- [ ] 5. Mutation per rule, on Git Bash and on WSL.
- [ ] 6. AC3 comparison with DienChan's real file; AC4 rehearsal with WSL.
- [ ] 7. Docs (AC7), with the documented commands run; TEST_MATRIX row.
- [ ] 8. Full gate on Git Bash and on WSL.

## Acceptance Criteria

- [ ] AC1 block in every mode that writes
- [ ] AC2 merge of an existing `.gitattributes`
- [ ] AC3 narrow block, DienChan's pins unchanged
- [ ] AC4 end-to-end rehearsal with WSL
- [ ] AC5 exec-bit check in `harness-check.sh`
- [ ] AC6 `validate.sh` message
- [ ] AC7 `docs/ADOPTION.md`

## Validation

- [ ] `bash scripts/validate.sh quick` (shellcheck on `PATH`) — whole gate
- [ ] mutation run — each new rule has a case that fails without it
- [ ] `git check-attr` before/after on DienChan's `.gitattributes`
- [ ] AC4 rehearsal script — Windows commit and clone, run by WSL Debian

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

- 2026-12-15: Intake done and approved under the user's delegation of
  2026-12-15. Worktree and branch created from main (origin/main fetched,
  nothing to merge). todo → in_progress. HEAD: 0fb7713

## Confusions

<!-- only include when something was genuinely unclear during execution -->
