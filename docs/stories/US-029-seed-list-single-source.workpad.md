# US-029 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-029-seed-list-single-source.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold@e433228`

## Plan

- [ ] 1. `docs/ADOPTION.md`: replace the prose seed list with a `seeds`
  fenced block (AC1).
- [ ] 2. `--help`, README diagram, README "Seeds, not copies." bullet:
  describe seeds by rule and point to ADOPTION.md (AC2).
- [ ] 3. `scripts/harness-check.sh`: seed-list rule after the manifest drift
  check, same guard (AC3).
- [ ] 4. `tests/run.sh`: new case, registered in `ALL_CASES` (AC4); mutation
  of the rule killed.
- [ ] 5. `validate.sh quick` green with shellcheck; supervise; review.

## Acceptance Criteria

- [ ] AC1 `seeds` block in ADOPTION.md equals the manifest seed targets
- [ ] AC2 no other seed name lists; pointers to ADOPTION.md
- [ ] AC3 harness-check fails on (a) missing, (b) extra, (c) no block; CRLF safe
- [ ] AC4 new case registered and green
- [ ] AC5 `install_*` cases unchanged and green

## Validation

- [ ] `bash scripts/validate.sh quick` (shellcheck on `PATH`) — whole gate
- [ ] `TESTS_ONLY=<new case> bash tests/run.sh` — AC3/AC4
- [ ] mutation: rule's comparison disabled → new case fails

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

- 2026-12-14: Synced main with origin/main. Result: clean. HEAD: e433228
- 2026-12-14: Intake: normal lane, 1 flag (Public contracts). Human chose
  "one list + rule". Found a fourth copy at README "Seeds, not copies."
  naming only 3 of 6 seeds (already drifted). todo → in_progress.
