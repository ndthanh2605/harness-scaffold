# US-017 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-017.md. -->

**Environment:** `win10-gitbash:F:/Projects/harness-scaffold@984cec4`

## Plan

- [x] 1. Red: `case_install_tilde_target`, `case_install_drive_target`
- [x] 2. Fix `expand_path` (tilde strip, drive-path branch)
- [x] 3. Green + no-`cygpath` equivalence + real `cygpath` by hand
- [x] 4. Docs: TEST_MATRIX row, backlog statuses, ROADMAP
- [x] 5. harness-supervise (fresh agent), then human_review

## Acceptance Criteria

- [x] AC1 quoted `~/proj` → `$HOME/proj`, no `$HOME/~`
- [x] AC2 stub `cygpath`: `C:/proj` and `C:\proj` → `cygpath -u` result;
  a failing `cygpath` → exit 1, nothing installed in `$PWD`
- [x] AC3 real `cygpath`: `C:/...` target installs
- [x] AC4 other forms unchanged; all cases green
- [x] AC5 shellcheck 0 findings, no disable directive

## Validation

- [x] Red, unfixed installer (`git stash` of `scripts/install-harness.sh`):
  `TESTS_ONLY="install_tilde_target install_drive_target" bash tests/run.sh`
  → `FAIL: install_tilde_target: ... Parent directory does not exist:
  <tmp>/home.XXXX/~` and `FAIL: install_drive_target: ... Parent directory
  does not exist: /f/Projects/harness-scaffold/C:`. 2 of 2 failed.
- [x] Green after the fix: same command → 2 of 2 passed.
- [x] AC3, real `cygpath` (`/usr/bin/cygpath`): `--directory
  C:/Users/.../Temp/tmp.X/proj` → rc 0, `scripts/harness-check.sh` under
  `/tmp/tmp.X/proj`; the backslash form (`cygpath -w` + `\proj2`) → rc 0,
  installed under `proj2`.
- [x] AC4: relative `rel` → rc 0, installed under `rel/`; `~` with a temp
  `HOME` → installed into that `HOME`. `expand_path` from HEAD and from the
  working tree, both run with `PATH=/nonexistent` (no `cygpath`), give
  identical output for `C:/proj`, `C:\proj`, `rel/x`, `/abs`, `~`.
- [x] AC4/AC5: `bash scripts/validate.sh quick` → harness-check ok (17
  packets), `ok: shellcheck: shell gates clean`, 25/25 cases.
- [x] Failing `cygpath` (supervise finding): stub exits 1 with no output,
  `--directory 'C:/nope'` from an empty repo. Red before the guard:
  `expected exit 1, got 0; ... Done. Created: 47`. Green after: exit 1,
  `cygpath could not convert`, no `scripts/` in `$PWD`. Real `cygpath`
  `C:/...` install still rc 0. Quick green again: shellcheck clean, 25/25.

## Deviations

None.

## Notes

- 2026-12-10: Synced main with origin/main. Result: clean. HEAD: 984cec4.
- 2026-12-10: todo → in_progress.
- 2026-12-10: shellcheck flagged the test's literal `"~/proj"` (SC2088). A
  `sed` rewrite dropped the backslash and left a bare `~/proj` (same slip
  as US-016), which the test's own shell expanded to the real home: the red
  run installed into `C:/Users/<user>/proj`. Every file there was newer
  than 30 minutes and only the harness payload; removed it. Fixed with the
  Edit tool to `\~/proj` (a literal, verified with `set -- \~/proj`), then
  reran red and green and confirmed no `~/proj` or `~/~` in the real home.
  Lesson for the gardener: rewrites that contain `\~` should not go
  through `sed` replacement text.
- The backlog suggested a case that runs only where `cygpath` exists and
  skips elsewhere. A stub `cygpath` makes the case run everywhere instead,
  so Linux CI exercises it too; the real `cygpath` is proven by hand (AC3).
  Not an invariant crossing (proof method chosen at story creation).
- 2026-12-10: harness-supervise (fresh agent) on `984cec4..a626f65`: all
  L0–L2 checks verified. Needs-decision items: (1) a failing `cygpath`
  installed silently into `$PWD` — fixed here (guard in `expand_path`,
  two-step call site, red-first check); (2) it could confirm only that
  `~/proj` and `~/~` are gone after the stray install, not that nothing
  else was written — the installer writes only under its target, and the
  stray target was that one directory. Rechecked: no `~/proj`, `~/~`, `~/p`.
- 2026-12-10: in_progress → human_review.
- 2026-12-10: human approved in chat ("duyệt"); status human_review → done.

## Confusions

None.
