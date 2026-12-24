# US-057 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-057-every-script-ships.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-057-every-script-ships@6992305`

## Plan

- [x] 1. `scripts/harness-check.sh`: after the skill checks, list every file under
  `scripts/` (find, so fixtures without git work too) and require each to be a
  manifest source, a `SCOUT_FILES` entry (parsed from its one line in the installer),
  or in a new `local_only_scripts` list
  - [x] 1.1 `local_only_scripts=(scripts/install-harness.sh)`: the installer runs from
    this repository and does not install itself
- [x] 2. `tests/run.sh`: extend `case_manifest_skill_file_missing` (or a sibling case)
  with an unlisted `scripts/x.sh` (fails, file named), then listed in the manifest
  (passes), then in `local_only_scripts` (passes); and a `SCOUT_FILES` entry removed
  (its file fails)
- [x] 3. TEST_MATRIX row

## Acceptance Criteria

- [x] AC1 check covers manifest, SCOUT_FILES, local_only_scripts; this repo passes
- [x] AC2 case: unlisted fails, listed or excluded passes; new message printed by a case
- [x] AC3 quick green; matrix; backlog archive and ROADMAP tick in the `done` commit

## Validation

- [x] `TESTS_ONLY="manifest_script_not_shipped manifest_skill_file_missing" bash tests/run.sh`
- [x] `bash scripts/validate.sh quick`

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
- 2026-12-24: quick on `2742313` green (145/145, 7m35.0s). One local red run of the new case on a fixture sed that did not match the 4-space indent; fixed before the commit. in_progress → human_review; supervise next.

- 2026-12-25: supervise (fresh subagent, 6992305..a4d23b4): Declared Files, rerun (2/2, quick 145/145), consumer skip, CRLF and `src:dst` verified. Finding: the contract says *tracked* files and the Design Notes say `git ls-files` in a work tree, but the code used `find` only, so an untracked `scripts/__pycache__/*.pyc` or editor swap file turns quick red with a wrong hint. Decision (delegated): fix the code to match the contract. human_review → rework.

- 2026-12-25: rework → in_progress. Step 1, AC1 and the quick run reopened: list `git ls-files -- scripts` inside a git work tree, `find` outside one; the case adds the git paths.
- 2026-12-25: `b7e44f2` lists `git ls-files -- scripts` in a work tree; the case shows the find-only version failing. quick green (145/145, 7m33.7s). in_progress → human_review; second supervise next.

- 2026-12-25: second supervise (fresh subagent, ..8e933f3): fix verified, rerun 2/2 and quick 145/145, subdirectory, linked worktree, staged-only and `GIT_INDEX_FILE` runs all correct. Two edges left untested and accepted: a file deleted but not staged as deleted is still listed (the hint leads to staging the deletion); with `core.quotePath` a non-ASCII name under `scripts/` would come out quoted (none today). The second goes in the ledger with the `done` commit.
- 2026-12-25: approved for merging under the human's delegation of 2026-12-24 23:23. human_review → merging.
- 2026-12-25: pushed 6992305..8982ca0; CI run 51636249716 green. merging → done.

## Confusions
