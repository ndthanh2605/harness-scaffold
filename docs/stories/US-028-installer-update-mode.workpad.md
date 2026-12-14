# US-028 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-028-installer-update-mode.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold@485f0f6`

## Plan

- [x] 1. Seeds: copy `docs/ARCHITECTURE.md`, `docs/stories/README.md`,
  `docs/stories/backlog.md` to `docs/templates/seed/` (same relative path
  under `seed/`); switch their manifest entries to `src:dst` (AC2, AC5).
- [x] 2. `--update` flag, `docs/HARNESS.md` guard, update branch in
  `copy_file()` before the `FORCE` branch, CR-insensitive comparison,
  summary lines (AC1, AC3, AC4).
- [x] 3. `--help`, `docs/ADOPTION.md`, README overlay diagram (AC6).
- [x] 4. `tests/run.sh` cases for AC1–AC4; mutation per rule (seed skip,
  backup, CR compare, guard), each mutation checked as applied.
- [x] 5. E2E: `--update --dry-run` on a scratchpad copy of DienChan.
- [x] 6. `validate.sh quick` with shellcheck on `PATH`; time it (was
  1m25s); TEST_MATRIX row; supervise (fresh agent); human_review; push;
  Linux CI.

## Acceptance Criteria

- [x] AC1 changed managed file replaced, backup written, logged `updated`
- [x] AC2 existing seeds untouched (incl. 3 new ones); missing seed created
- [x] AC3 CR-only difference skipped; second run `updated: 0`
- [x] AC4 no `docs/HARNESS.md` → exit 1, nothing written, fix stated
- [x] AC5 fresh install output unchanged; existing `install_*` cases green
- [x] AC6 `--help`, ADOPTION.md, README diagram document it

## Validation

- [x] `TESTS_ONLY="<new cases> install_fresh_and_idempotent install_merge_keeps_own_content" bash tests/run.sh`
- [x] `time bash scripts/validate.sh quick` (shellcheck on `PATH`) — ends
  `=== validate:quick passed ===`
- [x] `gh run watch <id> --exit-status` — Linux CI green

## Deviations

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

- 2026-12-14: Synced main with origin/main. Result: clean. HEAD: 485f0f6
- 2026-12-14: Intake: normal lane (Public contracts, Existing behavior). The
  human chose: new `--update` flag; overwrite a changed managed file after a
  backup (no checksum state); make `docs/stories/backlog.md`,
  `docs/stories/README.md`, `docs/ARCHITECTURE.md` seeds.
- 2026-12-14: Read-only comparison of consumer installs, CRs ignored:
  DienChan and LeanGoes-Dict differ from source on `stories/backlog.md`
  (+89 / +77 consumer lines) and `stories/README.md` (+410 / +17); every
  other differing managed file holds older harness text (for example the
  retired "PR linked" lines). LeanGoes-Dict is CRLF, so a plain `cmp` would
  flag nearly every file. MySpending
  (`C:\Users\Hypocrite\AndroidStudioProjects\MySpending`) runs a different
  harness (`.harness-core/`, no `HARNESS:BEGIN` marker, no
  `docs/HARNESS.md`), so it is not evidence for this manifest. It does show
  why `--update` must refuse a target without `docs/HARNESS.md`: its own
  `docs/README.md` and `docs/product/README.md` share paths with managed
  files.
- 2026-12-14: Implemented. `update_file()` in `scripts/install-harness.sh`
  (seed skip, CR-insensitive compare, backup then replace; remote mode writes
  through the existing file so mktemp's 0600 never reaches it); guard before
  any write; three seeds under `docs/templates/seed/`. Smoke test in the
  scratchpad: AC1–AC4 as specified.
- 2026-12-14: `case_decision_citation` appended its citations to
  `docs/ARCHITECTURE.md` as "a shipped file". That file now ships from
  `docs/templates/seed/ARCHITECTURE.md`, so the check (correctly) no longer
  scans it, the expected violation disappeared and the case failed. It now uses
  `docs/GLOSSARY.md`, still shipped at its own path; assertions unchanged.
  Not a deviation: `tests/run.sh` is declared and no story invariant names
  that case.
- 2026-12-14: Mutations, each `cmp`-checked as applied, then restored from a
  scratchpad copy: M1 seed skip removed → `install_update_keeps_seeds` FAIL
  ("changed the seed docs/TEST_MATRIX.md"); M2 backup `cp` removed → FAIL
  ("did not back up"); M3 CR compare removed → FAIL ("rewrote
  docs/GLOSSARY.md"); M4 guard removed → `install_update_needs_install` FAIL
  (exit 0, "Created: 48"). Not mutated: the remote `chmod +x`, because MSYS
  reports `-x` for any `.sh` file, so the case cannot kill it on Windows.
- 2026-12-14: E2E on a scratchpad copy of DienChan (`CLAUDE.md`, `.claude`,
  `docs`, `scripts`, `.harness`; the real repo untouched): `--update
  --dry-run` then `--update` → created 6, updated 25, skipped 18; the five
  project-owned files byte-identical to DienChan. The upgraded
  `harness-check.sh` then reports one real DienChan violation (a `done`
  story with `Evidence` still `Pending`), a rule DienChan's old copy lacked.
- 2026-12-14: `validate.sh quick` (shellcheck 0.12.0 on `PATH`): 44 cases,
  `=== validate:quick passed ===`, real 1m50.7s (sys 3m55s). Baseline at
  `83410d0` on the same machine today: 1m35.6s. Starting the 31 s case
  first gave 1m53.3s, so that change was reverted. Under the 2m00s target,
  but the handoff's "rung slows again" trigger fired: backlog item "Quick
  Gate Is Back Near 2m00s After the Update-Mode Cases" filed.
- 2026-12-14: Filed backlog "ADOPTION.md Says the Installer Overwrites
  CLAUDE.md" (pre-existing, out of scope).
- 2026-12-14: `harness-supervise` (fresh subagent, range 485f0f6..64d94a3):
  no defect, no ledger row. All 11 touched files declared; Deviations
  "None." accepted (the `decision_citation` fixture change keeps every
  assertion). Rerun: `=== validate:quick passed ===`, 44 cases, real 2m2.1s
  while its own scratch installs ran alongside. It reran AC1–AC5 itself:
  two `--update` runs in a row both `updated: 0`; `--update --force` keeps
  seeds; the guard writes nothing, even for a missing target dir; the three
  seeds are byte-identical to their 485f0f6 sources. It did not rerun the
  DienChan E2E (the scratch copy was gone). For the human: the rung timing
  against the 2m00s target (backlog item filed); Linux CI and the
  TEST_MATRIX row come at push and close-out. No L3 category touched.
- 2026-12-14: in_progress → human_review.
- 2026-12-14: Human approved in chat ("duyệt, push và đóng story đi"),
  accepting the quick-rung timing with the speed work left to its backlog
  item. human_review → merging.
- 2026-12-14: Push gate green (1m44.4s). Pushed 485f0f6..1e3bfbb; Linux CI
  run 49249296255 green. Closed out: Evidence, TEST_MATRIX row, backlog item
  archived, ROADMAP ticked. merging → done.
