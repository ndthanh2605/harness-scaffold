# US-022 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-022.md. -->

**Environment:** `win32:F:/Projects/harness-scaffold@43e5bbc`

## Plan

- [x] 1. Red first: new `case_manifest_skill_file_missing` in `tests/run.sh`; run it against the unchanged `harness-check.sh`, expect red
- [x] 2. Widen the drift check in `scripts/harness-check.sh` (every file under a skill dir; local-only dirs exempt); case green
- [x] 3. `scripts/validate.sh` note + header comment; assertion in `case_install_fresh_and_idempotent`
- [x] 4. `audit.md` suggested ledger id; sweep every shipped file for repo-local pointers
- [x] 5. Docs: `docs/HARNESS.md` L0 bullet, `README.md` "One manifest.", TEST_MATRIX row
- [x] 6. `validate.sh quick` with `ok: shellcheck`; commit; supervise (fresh agent); push; CI
- [x] 7. Close-out after human approval: archive backlog item, ledger row `promoted-L0`, story `done`

## Acceptance Criteria

- [x] AC1 `audit.md` suggested id; shipped-file sweep clean
- [x] AC2 `validate.sh` note text + test assertion
- [x] AC3 drift check covers every skill file, local-only exempt
- [x] AC4 new case red before, green after; D1 assertion kept
- [x] AC5 docs, matrix (backlog/ledger at close-out)
- [x] AC6 quick green locally and in CI

## Validation

- [x] `bash scripts/harness-check.sh` — green on the real repo
- [x] `TESTS_ONLY="manifest_skill_file_missing install_fresh_and_idempotent manifest_local_only_and_missing" bash tests/run.sh` — green; new case red on the old check
- [x] `bash scripts/validate.sh quick` — `ok: shellcheck` and `passed`
- [x] CI `quick.yml` green on the pushed head

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — Shipped-file sweep found a second repo-local pointer  (status: ratified)
- Planned: AC1 sweep finds nothing beyond `audit.md:38`; Declared Files list only `audit.md` among skill files.
- Actual / proposed: `.claude/skills/harness-supervise/SKILL.md:123` ends "`in_progress → human_review` step (see US-004)." US-004 is this repo's story packet; no story packet ships, so a consumer gets a pointer to nothing. Proposed: delete "(see US-004)" (the sentence stands without it) and declare the file.
- Crosses invariant: Declared Files (`.claude/skills/harness-supervise/SKILL.md` not listed).
- Why: AC1 asked for the sweep; this is its one real hit. The other hits are illustrative ids (`US-001`, `story/E07-US-007-login`, `US-014-manager-updates-role.md`) in templates, examples and docs that describe naming, not pointers to existing files.
- Resolution: ratified by the human 2026-12-12 ("Ratify, fix it"). "(see US-004)" deleted; file declared in the story packet.

## Notes

- 2026-12-12: Intake: normal lane, 1 flag (existing behavior). Human decision: one story for all three fixes.
- 2026-12-12: Synced main with origin/main. Result: clean. HEAD: 43e5bbc
- 2026-12-12: Status todo → in_progress.
- 2026-12-12: Red first: `TESTS_ONLY="manifest_skill_file_missing"` rc 1 on the unchanged check ("expected exit 1, got 0 ... no violations"). Drift check widened (`find .claude/skills -mindepth 2 -type f`; files under a `local_only_skills` dir exempt; any manifest entry under such a dir fails, message unchanged for `SKILL.md`); case green, `manifest_local_only_and_missing` still green; real repo green (both reference files are in the manifest). Note: the check now also fails on any untracked stray file under a skill dir (editor backup, `.DS_Store`): nothing is excluded silently, by design.
- 2026-12-12: validate.sh note and header comment replaced; `install_fresh_and_idempotent` now runs `validate.sh quick` in the fresh install and expects the new note and no "harness-only repo"; red on the HEAD `validate.sh` (rc 1, old note shown), green on the new one. US-021 D1 assertion kept.
- 2026-12-12: audit.md:38 now "suggested ledger id". Sweep: 47 manifest sources + managed CLAUDE.md block, whole-word grep for the 13 ledger ids, `US-0NN`, `DienChan`. Real hit beyond audit.md: harness-supervise SKILL.md:123 "(see US-004)" → D1, ratified, fixed. Remaining hits are illustrative ids (docs/stories/README.md, docs/FEATURE_INTAKE.md:134, .harness/README.md:67-68, .harness/deviation-scan.example, scripts/new-story.sh:32).
- 2026-12-12: First full `validate.sh quick` reported 36 cases (same as before): the new case was not in `ALL_CASES`, so only `TESTS_ONLY` ran it. Registered it; rerun 37 cases, `ok: shellcheck`, passed. Tallied as ledger row `test-case-not-registered` (count 1).
- 2026-12-12: Docs: HARNESS.md L0 bullet, README "One manifest.", TEST_MATRIX US-022 row.
- 2026-12-12: harness-supervise (fresh agent) on 43e5bbc..08f213b: all checks verified, no defect, no ledger row; CI pending (not pushed). Status in_progress → human_review.
- 2026-12-12: Pushed 43e5bbc..fada671; CI quick.yml run 48992879191 green (`ok: shellcheck`, 37 cases). Human approved ("duyet"). Close-out: backlog item archived as implemented, ledger `manifest-reference-file-unchecked` → promoted-L0, gardener diff sweep 43e5bbc...fada671 (no weed; L2 debt 0), status human_review → done.
