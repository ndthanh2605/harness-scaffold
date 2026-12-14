# US-028 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-028-installer-update-mode.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold@485f0f6`

## Plan

- [ ] 1. Seeds: copy `docs/ARCHITECTURE.md`, `docs/stories/README.md`,
  `docs/stories/backlog.md` to `docs/templates/seed/` (same relative path
  under `seed/`); switch their manifest entries to `src:dst` (AC2, AC5).
- [ ] 2. `--update` flag, `docs/HARNESS.md` guard, update branch in
  `copy_file()` before the `FORCE` branch, CR-insensitive comparison,
  summary lines (AC1, AC3, AC4).
- [ ] 3. `--help`, `docs/ADOPTION.md`, README overlay diagram (AC6).
- [ ] 4. `tests/run.sh` cases for AC1–AC4; mutation per rule (seed skip,
  backup, CR compare, guard), each mutation checked as applied.
- [ ] 5. E2E: `--update --dry-run` on a scratchpad copy of DienChan.
- [ ] 6. `validate.sh quick` with shellcheck on `PATH`; time it (was
  1m25s); TEST_MATRIX row; supervise (fresh agent); human_review; push;
  Linux CI.

## Acceptance Criteria

- [ ] AC1 changed managed file replaced, backup written, logged `updated`
- [ ] AC2 existing seeds untouched (incl. 3 new ones); missing seed created
- [ ] AC3 CR-only difference skipped; second run `updated: 0`
- [ ] AC4 no `docs/HARNESS.md` → exit 1, nothing written, fix stated
- [ ] AC5 fresh install output unchanged; existing `install_*` cases green
- [ ] AC6 `--help`, ADOPTION.md, README diagram document it

## Validation

- [ ] `TESTS_ONLY="<new cases> install_fresh_and_idempotent install_merge_keeps_own_content" bash tests/run.sh`
- [ ] `time bash scripts/validate.sh quick` (shellcheck on `PATH`) — ends
  `=== validate:quick passed ===`
- [ ] `gh run watch <id> --exit-status` — Linux CI green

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
