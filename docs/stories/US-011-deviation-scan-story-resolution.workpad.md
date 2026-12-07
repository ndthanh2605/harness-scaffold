# US-011 Workpad

**Environment:** `local:F:/Projects/harness-scaffold@51833d9`

## Plan

- [x] 1. Reproduce the three defects in a temp clone
- [x] 2. Rewrite story resolution + base resolution in `.harness/deviation-scan.example`; tighten `MARKER_RE`
- [x] 3. Document resolution in `.harness/README.md`
- [x] 4. Fixtures AC1–AC4; `validate.sh quick`
- [x] 5. TEST_MATRIX row, backlog statuses, ledger, ROADMAP tick
- [x] 6. harness-supervise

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

### harness-supervise (2026-12-07, fresh agent, range 51833d9..b299aef)

All L0–L2 checks confirmed: Declared Files 8/8, no open deviations, quick green, AC1–AC5 reproduced with the agent's own fixtures (plus `story/US-01-x` → no packet rc 1, epic-folder packet, CRLF packet/workpad, invalid workpad SHA → merge-base fallback). No L3 items. Findings:
1. Duplicate id on a `story/*` branch → silent rc 141 (`head` + pipefail) → fixed: all matches collected, several → listed, rc 1.
2. Missing `docs/stories` → silent rc 1 → fixed: early `skip` rc 0.
3. Untracked files never marker-scanned (pre-existing) → backlog item, not fixed here.
4. Base equal to HEAD scans nothing silently → fixed: printed warning.
Also: Evidence was still `Pending.` → filled.
- 2026-12-07: Supervise fixes 1, 2, 4 verified by fixtures (SUP1 list rc 1, SUP2 skip rc 0, SUP4 warning); all AC fixtures rerun green; quick green. [FLEX] internal code. Status in_progress → human_review. Awaiting human approval in chat.
- 2026-12-07: Human approved US-011 in chat ("duyet"). Status human_review → merging.
- 2026-12-07: Pushed 51833d9..1f6d379 to origin/main via harness-git-push (secret scan clean). Status merging → done.

### Garden Report — 2026-12-07 — diff 51833d9...HEAD @ 1f6d379

Pulled (tally only)

| id | kind | where | proposed fix |
| --- | --- | --- | --- |
| silent-exit-under-pipefail | unverifiable | .harness/deviation-scan.example (3 hits, 1 location) | already fixed in US-011; tally only |

Promoted: none. All marker-regex hits in the range are documentation of markers (regex, ACs, evidence), not workarounds. No timing patterns. No `warn:` budget lines. The 11 `|| true` in the hook are grep-no-match guards under `pipefail` (non-weeds, as in US-010).

Prune: none new.

Needs human decision (L3): none.

Ledger: `l1-scan-noop-on-main` → promoted-L1 (done in story); `xxx-marker-matches-placeholder` note updated; `silent-exit-under-pipefail` added at count 1; `Last sweep` → 1f6d379.
