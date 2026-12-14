# US-030 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-030-quick-gate-speed-after-update-mode.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold@c0daff7`

## Plan

- [ ] 1. Baseline: `time bash scripts/validate.sh quick` twice with
  shellcheck on `PATH`; per-case times of the hot spots (AC1).
- [ ] 2. Profile: subprocess counts of one `deviation-scan.example` run and
  one `install-harness.sh` fresh/update run, and where they come from (AC1).
- [ ] 3. Snapshot the current scripts as the differential reference.
- [ ] 4. `.harness/deviation-scan.example`: cut forks the profile names (AC2);
  differential run byte-identical; mutation per rewritten rule (AC3).
- [ ] 5. `scripts/install-harness.sh`: same (AC2, AC3), including `--update`,
  `--override`, `--dry-run` and the `file://` path.
- [ ] 6. Full suite + `validate.sh quick` twice, ≤ 1m40s (AC4, AC5);
  before/after table; supervise; review.

## Acceptance Criteria

- [ ] AC1 baseline (≥2 runs) and profile of both scripts recorded
- [ ] AC2 hot spots create fewer processes, citing the profile
- [ ] AC3 differential runs byte-identical; each rewritten rule killed by a mutation
- [ ] AC4 all 45+ cases registered and green; Linux CI green
- [ ] AC5 `real` ≤ 1m40s in two consecutive runs; before/after table

## Validation

- [ ] `bash scripts/validate.sh quick` (shellcheck on `PATH`) — whole gate, timing
- [ ] `TESTS_ONLY=<case> bash tests/run.sh` — per rewritten rule, green then red under mutation
- [ ] differential run old vs new — byte-identical behavior
- [ ] `gh run watch <id> --exit-status` — Linux CI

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

- 2026-12-14: Synced main with origin/main. Result: clean. HEAD: c0daff7
- 2026-12-14: Intake: normal lane, 2 flags (Existing behavior,
  Cross-platform), no hard gate. Human chose scope "deviation-scan +
  installer" (not the test fixtures). todo → in_progress.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
