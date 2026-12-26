# US-107 A piped install ignores the pinned source inside a harnessed repository

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

<!-- An auto-lane story keeps normal here: intake writes `Lane: auto` in the
     workpad Notes (docs/FEATURE_INTAKE.md → Lanes, Auto). -->

## Blocked By

None

## Product Contract

When `install-harness.sh` is read from stdin (`curl ... | HARNESS_SOURCE_BASE_URL="$base" bash -s -- ...`) it has no script file, so it never treats any folder as a harness checkout: it takes every file from `HARNESS_SOURCE_BASE_URL` (or the default base), wherever it is run. Before this story the script used the current folder in place of its own folder, so a run from `<project>/scripts` of a harnessed project (or from a subproject one level below one) copied the project's own files and silently ignored the pin. A run of a checkout file (`bash <checkout>/scripts/install-harness.sh`) is unchanged: it copies that checkout and downloads nothing.

## Relevant Product Docs

- `docs/ADOPTION.md` (Step 1: Install the harness; already describes the intended behaviour)

## Acceptance Criteria

- Piped into `bash -s` from `<harnessed project>/scripts` with a pinned `file://` base, the installer prints `Harness source: <base>` (not the project) and `--update` installs the base's files.
- Run from a checkout file with a dead `HARNESS_SOURCE_BASE_URL`, the installer still copies the checkout and never names the base.
- The existing install cases (`cdpath_root_lookup`, `install_gitattributes_every_mode`, `install_source_problems`, `install_remote_source`) still pass.

## Design Notes

- Domain rules: a local checkout is detected only when `BASH_SOURCE[0]` is non-empty and a regular file (a piped script or a process substitution like `/dev/fd/63` is not).

## Invariants & Flex

- `[INVARIANT]` The checkout form (`bash <checkout>/scripts/install-harness.sh`) keeps installing from the checkout; no new option or environment variable.
- `[FLEX]` The exact shape of the guard and the test case name.

## Declared Files

```files
scripts/install-harness.sh
tests/run.sh
docs/TEST_MATRIX.md
docs/stories/US-107-piped-install-source.md
docs/stories/US-107-piped-install-source.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | `TESTS_ONLY="install_piped_ignores_cwd_checkout cdpath_root_lookup install_gitattributes_every_mode install_source_problems install_remote_source" bash tests/run.sh`; red before the fix |
| E2E | n/a |
| Platform | shellcheck on `scripts/install-harness.sh` and `tests/run.sh` |
| Release | n/a |
| Model/Property | n/a |

## Stop Conditions

Extra stop conditions: none. (The usual ones are in `docs/HARNESS.md` →
`### Plan Deviation Protocol`.)

## Harness Delta

None: a bug fix in the installer and one test case.

## Evidence

- Red before the fix: the new case failed (`updated: 0`, the source was the project); see the workpad.
- Independent `harness-supervise`: fix correct across every start form; one older bug of the same kind (a backslash drive path read its folder as the current one) fixed in b4ac82b, red before on Windows; a second supervise of that fix found the relative form (`scripts\install-harness.sh`) still wrong, fixed the same way with its own red-before step.
- Pushed: 453481f..356a46d to origin/main on 2026-12-26 (the relative backslash-path fix, its tests, and an unrelated RECORD_FILES comment); quick green on Git Bash (201 passed, 5 n/a) and WSL (194 passed, 12 n/a); Linux CI run 51970191622 green (204 passed, 2 n/a). Opened and approved by the orchestrator from the US-106 backfill, under the user's go-ahead for the backfill.
- Pushed: c82d664..b4ac82b to origin/main on 2026-12-26. Final pass on b4ac82b: Git Bash `validate.sh quick` 201 passed, 5 n/a, shellcheck clean; `wsl-gate.sh quick` 194 passed, 12 n/a; Linux CI run 51950523058: 204 passed, 2 n/a.
