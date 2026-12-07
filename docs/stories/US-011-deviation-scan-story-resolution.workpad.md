# US-011 Workpad

**Environment:** `local:F:/Projects/harness-scaffold@51833d9`

## Plan

- [x] 1. Reproduce the three defects in a temp clone
- [x] 2. Rewrite story resolution + base resolution in `.harness/deviation-scan.example`; tighten `MARKER_RE`
- [x] 3. Document resolution in `.harness/README.md`
- [x] 4. Fixtures AC1–AC4; `validate.sh quick`
- [x] 5. TEST_MATRIX row, backlog statuses, ledger, ROADMAP tick
- [ ] 6. harness-supervise

## Acceptance Criteria

- [x] AC1 main + in_progress packet + `# HACK` → rc 1, marker + undeclared findings, also after push
- [x] AC2 `story/US-010-*` resolves US-010 packet only
- [x] AC3 none in_progress → skip rc 0; several → rc 1
- [x] AC4 `US-XXX` no finding; bare `XXX` finding
- [x] AC5 README documents resolution

## Validation

- [x] fixtures (temp clone) — AC1–AC4
- [x] `bash scripts/validate.sh quick` — harness self-check green

## Deviations

None.

## Notes

- 2026-12-07: Intake cleared (normal lane, 2 flags: existing behavior, weak proof). Scope taken from ROADMAP Phase 1 at the human's request ("continue per ROADMAP").
- 2026-12-07: Synced with origin/main. Result: clean (already up to date). HEAD: 51833d9
- 2026-12-07: Reproduced in a temp clone with the old hook: every main case `no story packet for this branch — skipping.` rc 0; `story/US-010-harness-gardener` → `story packet = docs/stories`.
- 2026-12-07: First run of the new hook: AC2 and AC3-none exited 1 silently. Cause: `[ test ] && printf` as the last loop command makes the `while` return 1, and `set -e` + `pipefail` abort the command substitution. Fixed with `if` bodies. [FLEX] internal code.
- 2026-12-07: All fixtures pass (see TEST_MATRIX US-011 row); extra fixtures for the `STORY_DIR` override and an in_progress high-risk bundle. Dogfood on the real repo resolves US-011, base 51833d9, clean. `validate.sh quick` green (11 packets).
- 2026-12-07: `xxx-marker-matches-placeholder` stays `tallied` (ledger rule: a pulled weed stays tallied); its `enforced at` cell names US-011.
