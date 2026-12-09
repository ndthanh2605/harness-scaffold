# US-015 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in execplan.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold@9577ed5`

## Plan

- [x] 1 Fill the bundle (overview, design, execplan, validation).
- [x] 2 Add `secret_scan_mixed_case`; run it red.
- [x] 3 Lowercase the path in the match line; run it green.
- [x] 4 AC5 mutations M1–M4.
- [x] 5 Docs: `scripts/README.md`, TEST_MATRIX, backlog, ROADMAP.
- [ ] 6 `validate.sh quick`, commit, fresh `harness-supervise`, push.

## Acceptance Criteria

- [x] AC1 staged mixed-case secrets → 14 `FAIL:` lines, original case
- [x] AC2 mixed-case clean names stay clean
- [x] AC3 range adding `X.PEM` → exit 1
- [x] AC4 every existing case passes
- [x] AC5 M1–M4 killed
- [x] AC6 docs current
- [ ] AC7 fresh supervise run

## Validation

- [x] `TESTS_ONLY=secret_scan_mixed_case bash tests/run.sh` — red, then green
- [x] `bash tests/run.sh` — AC4
- [ ] `bash scripts/validate.sh quick` — gate

## Deviations

None.

## Mutation Log

Driver: copy `git ls-files -co --exclude-standard` to a temp dir, `git init`,
apply one replacement to `scripts/secret-scan.sh`, run
`TESTS_ONLY=secret_scan_mixed_case bash tests/run.sh`.

- `M1-no-lowercase` (`"${p,,}" =~` → `"$p" =~`): killed. expected exit 1, got 0; `ok: secret-scan: 18 path(s) checked`
- `M2-fail-prints-lowercase` (staged `FAIL:` prints `${p,,}`): killed. expected `FAIL: .ENV matches`, got `FAIL: server.key matches ...`
- `M3-uppercase` (`"${p,,}"` → `"${p^^}"`): killed. expected exit 1, got 0
- `M4-range-fail-prints-lowercase` (range `FAIL:` prints `${p,,}`): killed. expected `FAIL: X.PEM matches`, got `FAIL: x.pem matches ...`

4 of 4 killed.

## Supervise Log

## Notes

- 2026-12-09: Synced main with origin/main. Result: clean. HEAD: 80f07b7
  (local commits `a2f1053` garden sweep, `9577ed5` backlog, not yet pushed).
- 2026-12-09: human approved the behavior in chat ("duyet") and delegated
  the ROADMAP order; placed before shellcheck. Status todo → in_progress.
- 2026-12-09: red first: `secret_scan_mixed_case` failed before the fix
  (`ok: secret-scan: 18 path(s) checked`, exit 0). Green after the one-line
  change; `bash tests/run.sh` 23 of 23 ok.
