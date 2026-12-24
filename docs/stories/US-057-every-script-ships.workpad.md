# US-057 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-057-every-script-ships.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-057-every-script-ships@6992305`

## Plan

- [ ] 1. `scripts/harness-check.sh`: after the skill checks, list every file under
  `scripts/` (find, so fixtures without git work too) and require each to be a
  manifest source, a `SCOUT_FILES` entry (parsed from its one line in the installer),
  or in a new `local_only_scripts` list
  - [ ] 1.1 `local_only_scripts=(scripts/install-harness.sh)`: the installer runs from
    this repository and does not install itself
- [ ] 2. `tests/run.sh`: extend `case_manifest_skill_file_missing` (or a sibling case)
  with an unlisted `scripts/x.sh` (fails, file named), then listed in the manifest
  (passes), then in `local_only_scripts` (passes); and a `SCOUT_FILES` entry removed
  (its file fails)
- [ ] 3. TEST_MATRIX row

## Acceptance Criteria

- [ ] AC1 check covers manifest, SCOUT_FILES, local_only_scripts; this repo passes
- [ ] AC2 case: unlisted fails, listed or excluded passes; new message printed by a case
- [ ] AC3 quick green; matrix; backlog archive and ROADMAP tick in the `done` commit

## Validation

- [ ] `TESTS_ONLY="manifest_script_not_shipped manifest_skill_file_missing" bash tests/run.sh`
- [ ] `bash scripts/validate.sh quick`

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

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

- 2026-12-24: todo → in_progress. US-056 (Blocked By) is done on main at 6992305.
  Every tracked file under `scripts/` today is a manifest source or in `SCOUT_FILES`,
  except `scripts/install-harness.sh` itself. The human delegated this session's
  decisions and approvals at 2026-12-24 23:23 (see the US-056 workpad).

## Confusions
