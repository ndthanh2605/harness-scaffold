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
- [x] 6 `validate.sh quick`, commit, fresh `harness-supervise`, push.

## Acceptance Criteria

- [x] AC1 staged mixed-case secrets → 14 `FAIL:` lines, original case
- [x] AC2 mixed-case clean names stay clean
- [x] AC3 range adding `X.PEM` → exit 1
- [x] AC4 every existing case passes
- [x] AC5 M1–M5 killed
- [x] AC6 docs current
- [x] AC7 fresh supervise run
- [x] AC8 ASCII-only fold in every locale

## Validation

- [x] `TESTS_ONLY=secret_scan_mixed_case bash tests/run.sh` — red, then green
- [x] `bash tests/run.sh` — AC4
- [x] `bash scripts/validate.sh quick` — gate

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
- `M5-no-locale-pin` (delete `export LC_ALL=C`): killed. expected exit 0 for `İD_RSA` under `LC_ALL=C.UTF-8`, got 1 (`FAIL: İD_RSA matches`)
- `M1-no-lowercase` rerun after the locale pin: killed.

5 of 5 killed.

## Supervise Log

- 2026-12-09, fresh agent, commit `6b20f5c`. Reran every Validation command
  (all green, 23 of 23 cases), Declared Files match exactly, M1–M4 killed
  independently. No blocker. Findings:
  1. should-fix: `${p,,}` follows the locale; under a glibc
     `tr_TR.UTF-8`, `I` lowercases to dotless `ı`, so `ID_RSA` is missed (not
     reproducible on MSYS). Fixed: `export LC_ALL=C`, AC8, M5.
  2. nit: under UTF-8 locales `İD_RSA` (U+0130) and a Kelvin-sign `x.KEY`
     fold into hits that are not ASCII case variants, the execplan stop
     condition. Fixed by the same pin; asserted in AC8.
  3. nit: Supervise Log empty, AC7 unchecked. Fixed here.
  Not a deviation: no `[INVARIANT]` crossed (pattern, exit codes, output
  formats unchanged); the pin narrows behavior back to the approved design.
  The fold-is-ASCII invariant is now explicit in the execplan.

## Notes

- 2026-12-09: Synced main with origin/main. Result: clean. HEAD: 80f07b7
  (local commits `a2f1053` garden sweep, `9577ed5` backlog, not yet pushed).
- 2026-12-09: human approved the behavior in chat ("duyet") and delegated
  the ROADMAP order; placed before shellcheck. Status todo → in_progress.
- 2026-12-09: red first: `secret_scan_mixed_case` failed before the fix
  (`ok: secret-scan: 18 path(s) checked`, exit 0). Green after the one-line
  change; `bash tests/run.sh` 23 of 23 ok.
- 2026-12-10: AC8 red first (`İD_RSA` under `LC_ALL=C.UTF-8` → hit, exit
  1); green after `export LC_ALL=C`. The `tr_TR.UTF-8` branch passes on MSYS
  either way (its locale keeps `I` → `i`); it bites on glibc with that locale.
- 2026-12-10: pushed a2f1053..70c32e3. Status in_progress → human_review.
- 2026-12-10: human approved in chat; status human_review → done.
