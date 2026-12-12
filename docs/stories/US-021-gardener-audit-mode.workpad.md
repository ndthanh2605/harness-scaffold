# US-021 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-021.md. -->

**Environment:** `win32:F:/Projects/harness-scaffold@eedfcb0`

## Plan

- [x] 1. Write `.claude/skills/harness-gardener/references/audit.md` (four steps + report format)
- [x] 2. `SKILL.md`: `audit` row in Step 1, frontmatter description, pointer; stay ≤ 200 lines
- [x] 3. Manifest line in `scripts/install-harness.sh`
- [x] 4. Trial run on `F:\Projects\DienChan` (read-only; before/after `git status --porcelain`); report below
- [x] 5. Docs: README skill row, HARNESS.md Growth Rule sentence, TEST_MATRIX row (backlog archive + ROADMAP tick at close-out: the US-019 claim rule fails them while the story is not done)
- [x] 6. `validate.sh quick`, commit, push, CI, supervise

## Acceptance Criteria

- [x] AC1 SKILL.md lists `audit`, ≤ 200 lines
- [x] AC2 `references/audit.md` four steps with commands
- [x] AC3 Hard Boundary unchanged
- [x] AC4 shipped in manifest; golden install green
- [x] AC5 DienChan trial run, tree unchanged
- [x] AC6 docs, matrix, backlog, ROADMAP
- [x] AC7 quick green locally and in CI

## Validation

- [x] `bash scripts/harness-check.sh` — no gardener budget `warn:`
- [x] `TESTS_ONLY="install_fresh_and_idempotent" bash tests/run.sh` — install ships the reference file
- [x] DienChan before/after `git status --porcelain` diff empty
- [x] `bash scripts/validate.sh quick` — `ok: shellcheck` and `passed`
- [x] CI `quick.yml` green on the pushed head

## Deviations

### D1 — Golden install case does not prove references/audit.md ships  (status: ratified)
- Planned: Validation Integration row — `install_fresh_and_idempotent` green proves the fresh install carries `references/audit.md` (AC4).
- Actual / proposed: harness-supervise showed neither that case nor the manifest drift check looks at the file; deleting its manifest line keeps `harness-check.sh` green (only `SKILL.md` is checked in the file → manifest direction). The file does ship today (supervise: direct install, `cmp` identical). Proposed: add one assertion to `case_install_fresh_and_idempotent` in `tests/run.sh` (`[ -f "$t/.claude/skills/harness-gardener/references/audit.md" ]`), red when the manifest line is removed, and declare `tests/run.sh`.
- Crosses invariant: Declared Files (`tests/run.sh` not listed) and the AC4 proof method.
- Why: the evidence claimed a proof that did not exist (ledger `manifest-reference-file-unchecked`, count 2, tallied; widening the drift check to every skill file stays a separate story unless it reaches count 3).
- Resolution: ratified by the human 2026-12-12 ("Thêm assertion"). Assertion added; `TESTS_ONLY="install_fresh_and_idempotent" bash tests/run.sh` red (rc 1, "references/audit.md not installed") with the manifest line removed, green with it restored.

## Notes

- 2026-12-12: Intake: normal lane, 1 flag (weak proof). Human decision: DienChan run is report-only, nothing written there.
- 2026-12-12: Synced main with origin/main. Result: clean. HEAD: eedfcb0
- 2026-12-12: Status todo → in_progress.
- 2026-12-12: `references/audit.md` written; SKILL.md 180 lines (budget 200); manifest line added; `harness-check.sh` green, no warn.
- 2026-12-12: Trial run on DienChan. Procedure slip, recorded here: the first draft of A1 said "list outside-ladder checks, do not run them", and I ran the 10 `scripts/check-*.mjs` anyway. `git status --porcelain` still matched the A1 snapshot (`/tmp/tmp.UISuKlRyCB/before`), and a grep showed no real write, network call or subprocess (the only `writeFile` hits are a Capacitor mock in `check-native-export.mjs`). The run gave the strongest item below, so A1 now allows running a check whose source shows no write, network call or subprocess, with a second `git status` comparison. This is a FLEX wording change, not a crossed invariant: the AC5 proof method held.

### Trial report (AC5)

```
## Garden Report — 2026-12-12 — audit F:\Projects\DienChan @ a33d576 (master, 398 commits)
Report-only run (human decision 2026-12-12): nothing written to DienChan.

### Feedback (A1)
| rung        | rc | time | lines | skip lines | note |
| quick       | 0  | 31s  | 6     | 0          | harness-check only (67 packets); no .harness/quick; prints "harness-only repo" though app/src exists |
| integration | -  | -    | -     | -          | not configured |
| e2e         | -  | -    | -     | -          | not configured |
| platform    | -  | -    | -     | -          | not configured |
| release     | -  | -    | -     | -          | not configured |
Tree unchanged: yes (before/after porcelain diff empty, also after the check-* runs)
Outside the ladder: 10 scripts/check-*.mjs (all rc=0, 0–1 s each; 7 cited as
proof in docs/TEST_MATRIX.md), scripts/ui/check_ui_shell.py,
scripts/face3d/check_rebuild.py, scripts/android/smoke.mjs (needs emulator),
mobile/package.json stage/sync/build. No CI (.github/workflows absent).

### History (A2)
398 commits, 55 fix, 0 revert. 25 of the 55 fixes are review/supervise findings.
Top churn (6 months), workpad files left out (they churn by design):
docs/TEST_MATRIX.md (96), docs/stories/backlog.md (93), docs/stories/README.md (36),
app/src/app.js (27), data/points_thuong_dung.json (17), app/src/styles.css (15),
scripts/android/smoke.mjs (14). Left out: .claude/orchestra/broker/workpad.md (27)
and story workpads (25, 23, 17, 14, 14).
Fix clusters: E07 US-007 BACK path, 5 rounds (aefa6a7 2000a23 1584873 4cc8dea
9df7b03; app.js 5×, smoke.mjs 4×, check_ui_shell.py 4×); E05 US-010, 7 fixes
(build_point_atlas.py, check_rebuild.py, fit_mesh_to_chart.py, us010-quality*.py,
.gitattributes); line endings, 4 fixes (53b4541 00533b1 dc428da d960d20).

### Layers (A3)
| layer    | evidence or Not warranted |
| shape    | app/src split by concern (layers, overrides, photo, grid, face3d …); plain JS, no types; app.js still holds UI wiring and BACK state |
| static   | quick = harness-check only; no linter or type check in any rung |
| testing  | 11 tracked test_unit.py, all under .claude/orchestra/tasks/ (agent task scaffolds; none in app/ or scripts/, none in a rung); 10 check-*.mjs + scripts/fixtures pass but no rung runs them; 28 tracked .py scripts, check_rebuild.py not in a rung |
| formal   | warranted for the Android BACK / layer / wheel-zoom state: 5 review rounds on one path; Not warranted elsewhere (static content, data tables) |
| runtime  | throw/assert: app.js 0, course.js 3, data.js 4, photo.js 4; no health check (static app) |
| feedback | 1 of 5 rungs, 31 s, honest; all real proof outside validate.sh; no CI |
| judgment | 25/55 fixes came from review/supervise (L2); no docs/GARDEN_LEDGER.md, so none is tallied |

### Items (A4)
### Wire the check-* scripts into .harness/quick
Evidence: A1 — 10 checks rc=0 in ~2 s total, 7 cited in TEST_MATRIX, none run by validate.sh
Suggested Improvement: .harness/quick runs each scripts/check-*.mjs (L1)
Effort: S   Verify: bash scripts/validate.sh quick | grep -c 'check-'   (>= 10)   Risk: normal
### Upgrade the harness install (ledger, current gates)
Evidence: A3 judgment — no docs/GARDEN_LEDGER.md; quick prints the old "harness-only repo" note
Suggested Improvement: install-harness.sh --directory F:/Projects/DienChan --merge
Effort: S   Verify: test -f docs/GARDEN_LEDGER.md && bash scripts/harness-check.sh   Risk: normal
### Model the Android BACK / layer / wheel state
Evidence: A2 — 5 fix rounds aefa6a7..9df7b03 on one path, each proved only on the emulator
Suggested Improvement: pure reducer out of app/src/app.js + table-driven scripts/check-back.mjs (invariant/model rung)
Effort: M   Verify: node scripts/check-back.mjs (red on the aefa6a7 behaviour)   Risk: normal
### Pin line endings of every proof file
Evidence: A2 — 53b4541 00533b1 dc428da d960d20 across 3 files
Suggested Improvement: .gitattributes rule + quick check that no proof/fixture path is w/crlf (L1)
Effort: S   Verify: git ls-files --eol docs scripts/fixtures | grep -c 'w/crlf'   (0)   Risk: normal
### Test the high-churn app/src/app.js
Evidence: A2 — 27 changes, 10 fix commits (3425239, 9195bd1, 6abb284 …), 0 asserts
Suggested Improvement: move search/label/warning logic to modules covered by check-*.mjs; one case per fix
Effort: M   Verify: each case red on its fix's parent   Risk: normal
### Put the face3d checks in a rung
Evidence: A2 — US-010 cluster, 7 fixes in scripts/face3d/*.py; check_rebuild.py outside the ladder
Suggested Improvement: .harness/integration runs check_rebuild.py when it is offline-only
Effort: M   Verify: bash scripts/validate.sh integration   Risk: normal
### Configure the platform rung for the APK smoke
Evidence: A1 — platform not configured; scripts/android/smoke.mjs is the only BACK proof
Suggested Improvement: .harness/platform runs smoke.mjs, or prints skip with the emulator precondition
Effort: M   Verify: bash scripts/validate.sh platform   Risk: normal
### Tally the review/supervise findings
Evidence: A2 — 25/55 fixes are L2 findings, none tallied
Suggested Improvement: after the upgrade, seed the ledger rows below and mark L0-catchable ones
Effort: S   Verify: grep -c '^| ' docs/GARDEN_LEDGER.md   Risk: tiny
### Fix the literal %TEMP% file at the repo root
Evidence: git status — untracked `%TEMP%broker-tui.json` (an unexpanded Windows variable) and untracked .claude/orchestra/broker/reports/
Suggested Improvement: fix the path expansion in the broker tool; .gitignore the reports dir
Effort: S   Verify: git status --porcelain | grep -c 'TEMP%'   (0)   Risk: tiny
### Add CI for quick
Evidence: A1 — no .github/workflows; every gate runs only on one Windows machine
Suggested Improvement: a Linux workflow running validate.sh quick (harness-scaffold US-018 precedent)
Effort: S   Verify: gh run list --workflow quick.yml --limit 1   Risk: normal

### Needs human decision (L3)
- Emulator evidence re-committed every review round (files-*.png, verify-*.png,
  v8-*.log each committed 5× in the BACK cluster): keeping only final-round
  evidence changes what counts as proof — validation-requirement category.

### Ledger (proposed, not written)
| id | kind | count | impact | status |
| ladder-bypass-checks | unverifiable | 10 | proof cited in TEST_MATRIX but run by no rung | proposed |
| back-path-review-rework | unverifiable | 3 | 5 fix rounds aefa6a7..9df7b03 | proposed |
| line-ending-proof-drift | unverifiable | 3 | 53b4541 00533b1 dc428da d960d20 | proposed |
| face3d-fix-cluster | unverifiable | 3 | US-010: 7 fix commits | proposed |
| app-js-untested-churn | unverifiable | 1 | 10 fix commits, real bugs (3425239, 9195bd1) | proposed |
```

- 2026-12-12: `validate.sh quick` first run printed `skip: shellcheck not installed` (stale PATH, the known trap); rerun with the winget shellcheck dir on PATH: `ok: shellcheck`, 36/36 cases, `ok: install_fresh_and_idempotent`, passed.
- 2026-12-12: Out-of-scope discovery filed: backlog `validate.sh Calls Any Repo Without .harness/quick "Harness-Only"`.
- 2026-12-12: harness-supervise (fresh agent) on 4f3f2a8: all reruns green; 2 evidence defects tallied in docs/GARDEN_LEDGER.md (`manifest-reference-file-unchecked`, `audit-figure-unscoped`). Fixes: D1 assertion; trial report corrected (11 test_unit.py under .claude/orchestra/tasks/, churn filter named, header SHA a33d576); audit.md A3 now requires every count to state its scope.
- 2026-12-12: quick green after the fixes (`ok: shellcheck`, 36 cases). Status in_progress → human_review.
- 2026-12-12: Pushed eedfcb0..0022181; CI run 48979175780 green. Human approved. Gardener diff eedfcb0...0022181: no new weed (only marker hit is the template Stop Conditions line); L2 debt 1. Backlog item archived, ROADMAP ticked, status human_review → done.

## Confusions
