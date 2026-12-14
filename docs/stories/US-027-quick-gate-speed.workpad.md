# US-027 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-027-quick-gate-speed.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold@dd9b4fd`

## Plan

- [ ] 1. Profile (AC1): subprocess count per `harness-check.sh` run, and
  setup-vs-check time split of the slowest `tests/run.sh` cases.
- [ ] 2. Cut process creation at the hot spots the profile names (AC2).
- [ ] 3. Prove unchanged behavior: full suite, one mutation per changed
  check, reread each mutated file (AC3).
- [ ] 4. Fix the shellcheck `PATH` note in `docs/ROADMAP.md` (AC5).
- [ ] 5. Time `validate.sh quick` with shellcheck on `PATH`; before/after
  table (AC4).
- [ ] 6. TEST_MATRIX row; commit; supervise (fresh agent); human_review;
  push; Linux CI.

## Acceptance Criteria

- [ ] AC1 profile recorded before optimizing
- [ ] AC2 fewer process creations at profiled hot spots
- [ ] AC3 all cases registered and green, mutations killed, messages and
  exit codes unchanged, Linux CI green
- [ ] AC4 `real` ≤ 2m00s on Windows Git Bash with shellcheck on `PATH`
- [ ] AC5 ROADMAP shellcheck `PATH` note works

## Validation

- [ ] `time bash scripts/validate.sh quick` (shellcheck on `PATH`) — rung
  green, ≥ 41 cases, `real` ≤ 2m00s
- [ ] `TESTS_ONLY=<case> bash tests/run.sh` per changed check, green then red
  under mutation
- [ ] `gh run watch <id> --exit-status` on `quick.yml` — Linux CI green

## Before / After

| Run | real | user | sys | cases | shellcheck |
| --- | --- | --- | --- | --- | --- |
| Before (2026-12-14, `dd9b4fd`) | 4m25.8s | 2m06.5s | 6m44.7s | 41 | skipped (not on `PATH`) |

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

- 2026-12-14: Intake: normal lane (Existing behavior, Cross-platform); story
  and the ≤ 2m00s target approved by the human in chat ("duyet").
- 2026-12-14: Synced main with origin/main. Result: clean. HEAD: dd9b4fd
- 2026-12-14: todo → in_progress.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
