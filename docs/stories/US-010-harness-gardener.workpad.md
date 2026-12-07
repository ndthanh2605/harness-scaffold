# US-010 Workpad

**Environment:** `local:F:/Projects/harness-scaffold@8034422`

## Plan

- [x] 1. Write `.claude/skills/harness-gardener/SKILL.md`
- [x] 2. Add live + seed `GARDEN_LEDGER.md`; add skill + seed to install manifest
- [x] 3. Growth Rule lesson-placement order in `docs/HARNESS.md`
- [x] 4. Rule-budget warning in `scripts/harness-check.sh` + fixture
- [x] 5. Backlog proposals (C–G); pstack-routing row; CLAUDE.md skill list
- [x] 6. Dogfood one sweep; seed ledger with findings
- [x] 7. Validate, TEST_MATRIX row, harness-supervise

## Acceptance Criteria

- [x] AC1 skill exists, manifest-listed, drift check covers it
- [x] AC2 live + seed ledger, seed installed
- [x] AC3 Growth Rule placement order
- [x] AC4 budget warning fixture
- [x] AC5 backlog proposals
- [x] AC6 dogfood sweep seeds ledger

## Validation

- [x] budget fixture (temp copy, fake 250-line skill listed in manifest) — `warn: ... over budget (200)` rc 0; `HARNESS_BUDGET_SKILL=300` → 0 warns rc 0; 10-line skill → 0 warns rc 0; `HARNESS_BUDGET_CLAUDE_MD=50` → managed-block warn (103 lines); `HARNESS_BUDGET_SKILL=abc` → single warn naming the bad value, default used, rc 0
- [x] manifest drift fixture — gardener line removed → `FAIL: ... manifest is missing '.claude/skills/harness-gardener/SKILL.md'` rc 1
- [x] `bash scripts/validate.sh quick` — green, 10 packets

## Deviations

None.

## Notes

- 2026-12-07: Intake cleared (normal lane, 1 flag). Human chose "US-010 + budget check" and name `harness-gardener`.
- 2026-12-07: Synced with origin/main. Result: clean (already up to date). HEAD: 8034422
- 2026-12-07: Reproduce: no gardener/weed routine exists in `.claude/skills/`; Growth Rule names no lesson-placement order; installed pstack 0.15.51 has no samwise equivalent (closest: `principle-encode-lessons-in-structure`).
- 2026-12-07: First budget fixture run showed rc 1 — caused by the fake skill missing from the manifest (drift check), not the warning. Rerun with the fake skill added to the manifest isolates the warning: rc 0.
- 2026-12-07: Ledger `status` vocabulary gained `proposed` (promotion filed, not shipped) — needed to record the dogfood promotions honestly. [FLEX] (ledger columns/wording).

### Garden Report — 2026-12-07 — sweep @ 8034422 (dogfood)

Pulled (tally only)

| id | kind | where | proposed fix |
| --- | --- | --- | --- |
| crlf-justification-comment | justification-comment | scripts/harness-check.sh manifest-drift block | replace the 10-line defence with a CRLF fixture; keep one line |
| status-gate-prose | token-cost | CLAUDE.md Task Loop step 6 | candidate L0 check: `done` packet with `## Evidence` "Pending" fails |
| xxx-marker-matches-placeholder | token-cost | scripts/new-story.sh (1 location) | tighten `MARKER_RE` (backlog, tiny) |

Promoted (Rule of Three met)

| id | kind | count / impact | layer | proposed change |
| --- | --- | --- | --- | --- |
| l1-scan-noop-on-main | unverifiable | 1 / reproduced false-green gate | L1 | backlog "deviation-scan Is a No-Op in the Push-to-Main Workflow" |

Prune: no prose rule in CLAUDE.md or shipped skills is fully duplicated by an existing check. No `warn:` budget lines on the real repo (largest skill 169 lines; managed block 103 lines after this story).

Needs human decision (L3): none.

### harness-supervise (2026-12-07, fresh agent, range 8034422..9c1d1e7)

All L0–L2 checks confirmed (Declared Files 12/12, no open deviations, quick green, budget/drift/installer/dogfood fixtures reproduced). No L3 items. Findings and actions:
1. Non-numeric `HARNESS_BUDGET_*` produced shell errors + false warns → fixed: `budget_or_default` validates and falls back (fixture below).
2. Evidence counts off (102 vs 103 lines; "8" vs 6+1 backlog changes) → corrected in TEST_MATRIX and this workpad.
3. Rule-of-Three counting read broadly (3 hits in one file/one sweep; impact = reproduced fixture, not an observed bug) → escalated to human; not resolved here.
4. Pre-existing `deviation-scan` story-id parse bug (`US-010-...` → `US`, STORY_DIR = docs/stories) → appended to the existing backlog item's Evidence and Suggested Improvement.

Non-weeds checked: the 10 `|| true` uses are grep-no-match guards under `pipefail`, not swallowed errors.
- 2026-12-07: Supervise fixes committed; status in_progress → human_review. Awaiting human approval in chat and a decision on Rule-of-Three counting (supervise finding 3).
- 2026-12-07: Human decided supervise finding 3: Rule-of-Three `count` = distinct locations (files + later sweeps), repeats in one file count once. Applied to SKILL.md Step 4, Growth Rule, both ledgers; `xxx-marker-matches-placeholder` demoted to `tallied` (count 1). [FLEX] wording; no invariant crossed.
- 2026-12-07: Human approved US-010 in chat ("Duyệt và push"). Status human_review → merging.
- 2026-12-07: Pushed 8034422..dacd2fe to origin/main via harness-git-push (secret scan clean). Status merging → done.
