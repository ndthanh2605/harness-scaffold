# US-032 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-032-deviation-log.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-032-deviation-log@0fb7713`

## Plan

- [ ] 1. Cases first in `tests/run.sh` (`deviations_*`), one per parsing trap and
  per rule, registered in `ALL_CASES`; red before the script exists (AC1-AC7).
- [ ] 2. `scripts/deviations.sh`: one awk pass over all workpads (comments and
  fences skipped, status and `Crosses invariant` parsed, filters, summary line).
- [ ] 3. One mutation per rule, each confirmed applied (the file differs) and
  killed by a case.
- [ ] 4. AC1: independent count on this repo (Python, strips comments and
  fences) compared with the script entry by entry.
- [ ] 5. Ship: manifest entry (exec bit 100755), `scripts/README.md`,
  `README.md`, `docs/HARNESS.md` paragraph, `docs/TEST_MATRIX.md` row.
- [ ] 6. Full gate on Git Bash and on WSL Debian (mawk).

## Acceptance Criteria

- [ ] AC1 every real entry listed once with the fields; last line counts; independent count matches
- [ ] AC2 all four workpad locations read
- [ ] AC3 `--status`, `--story`, `--invariant` filter and combine; `US-03` does not match `US-031`
- [ ] AC4 comments, fences, spacing, text after the status, CRLF, odd titles, wrapped fields
- [ ] AC5 bad or missing status listed as `unknown`; missing field shown as missing
- [ ] AC6 no match or no workpad exits 0 with a message; wrong usage exits 2; nothing written
- [ ] AC7 help says the log covers only the current tree

## Validation

- [ ] `TESTS_ONLY="<case> ..." bash tests/run.sh` — each rule, green then red under mutation
- [ ] `bash scripts/deviations.sh` vs a Python count on this repo — AC1
- [ ] `bash scripts/validate.sh quick` (shellcheck on `PATH`) — whole gate
- [ ] the same suite on WSL Debian (mawk)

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

- 2026-12-15: Worktree F:/Projects/harness-scaffold.worktrees/US-032-deviation-log
  on branch story/US-032-deviation-log, based on main. Result: clean. HEAD: 0fb7713
- 2026-12-15: Intake done and approved by the human's delegation of 2026-12-15.
  todo → in_progress. Sibling worktree US-033 is being built by another agent;
  edits to `tests/run.sh`, the install manifest, `docs/TEST_MATRIX.md` and
  docs are kept small and local.
