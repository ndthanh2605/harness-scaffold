# US-101 harness-doctor finds opt-in paths by structure, not a hand-kept list

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None.

## Product Contract

The skills check of `scripts/harness-doctor.sh` does not flag a path a skill
names when that path is one a project opts into, and it decides this from the
path's shape, not from a list of names:

- A named path with a `.example` beside it is opt-in (unchanged).
- A `.harness/<name>` with no extension and no subfolder is opt-in: a rung hook
  or a one-line setting a human writes. The installer ships only `.harness/`
  files with an extension (`README.md`, `*.example`).
- Any other missing path a skill names is still a problem, including a missing
  shipped `.harness/` file such as `.harness/README.md`.

A new opt-in setting a skill names (for example `.harness/new-flag`) needs no
change to the doctor.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → harness-doctor Opt-In Paths Are a Hand-Kept List
- `scripts/README.md` → `harness-doctor.sh`
- `docs/GARDEN_LEDGER.md` → row `doctor-optin-skip-hand-kept`

## Acceptance Criteria

- AC1: a skill naming `.harness/new-flag` (no file, no `.example`) gives no
  doctor problem.
- AC2: with `.harness/README.md` (a manifest-listed file) deleted, a skill
  naming it is still reported as a problem.
- AC3: the installer manifest lists no extensionless `.harness/` file (the
  structural rule's premise), checked in the same test case.
- AC5: a missing `.harness/<dir>/<name>` a skill names is still reported.
- AC6 (harness repository only): every extensionless `.harness/<name>` a
  shipped skill names in backticks is named in `.harness/README.md`, so a typo
  such as `.harness/git-mdoe` fails the suite.
- AC4: `doctor_clean_install`, `doctor_lists_problems` and `cdpath_root_lookup`
  still pass; a consumer install without `--with-scout` still reports no
  problem with the scout exception removed.

## Design Notes

- The skills check walks every backticked path under `scripts/`, `docs/`,
  `.harness/`, `.claude/` or `references/` in `.claude/skills/*/SKILL.md` and
  `.claude/skills/*/references/*.md`. It cannot read the install manifest:
  `install-harness.sh` is not installed downstream, so the rule is by shape.
- Rule: `case "$target" in .harness/*/*|.harness/*.*) ;; .harness/*) continue ;; esac`.
- Scout files (decided by the agent): the hand-kept exception for
  `scripts/scout-hook.sh` and `scripts/scout-enrich.py` is dropped, not
  replaced. No skill names either in backticks today, so it was dead; if a
  skill ever names one, `doctor_clean_install` (consumer install without
  `--with-scout`) fails in the suite before the change reaches an install. A
  prose opt-in marker in skill text was rejected: it would be a second
  hand-kept convention.
- The manifest premise (no extensionless `.harness/` file is shipped) is
  guarded in `tests/run.sh`, not in the shipped `harness-check.sh` (decided by
  the agent: the manifest exists only in the harness repository).

## Invariants & Flex

- `[INVARIANT]` The doctor still reports every missing path a skill names that
  is not opt-in by the rule above; its output format and exit codes do not
  change.
- `[INVARIANT]` Proof: test case `doctor_optin_by_structure` in `tests/run.sh`,
  red at bf52742.
- `[FLEX]` The exact `case` pattern and comment wording.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

```files
scripts/harness-doctor.sh
tests/run.sh
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
.harness/README.md
docs/stories/US-101-doctor-optin-by-structure.md
docs/stories/US-101-doctor-optin-by-structure.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | `TESTS_ONLY=doctor_optin_by_structure bash tests/run.sh` (red before, green after); `TESTS_ONLY` runs of `doctor_clean_install`, `doctor_lists_problems`, `cdpath_root_lookup`; `bash scripts/harness-check.sh` |
| E2E | n/a |
| Platform | n/a |
| Release | `bash scripts/validate.sh quick` (run once by the orchestrator) |
| Model/Property | n/a |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- A planned interface, signature, dependency, or data model does not work as
  specified and must change.
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.
- The only way to make something pass is a workaround, `TODO`/`FIXME`/`HACK`,
  or a suppressed warning / type error.
- An architecture constraint must be bent.

## Harness Delta

Answers the backlog item "harness-doctor Opt-In Paths Are a Hand-Kept List"
(status set to accepted; the close-out to implemented is done later). Ledger
row `doctor-optin-skip-hand-kept` is now covered by structure plus the test
case `doctor_optin_by_structure`.

## Workpad

Execution state lives in `docs/stories/US-101-doctor-optin-by-structure.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Red before (new case against the bf52742 doctor):
  `TESTS_ONLY=doctor_optin_by_structure bash tests/run.sh` →
  `FAIL: doctor_optin_by_structure: harness-doctor.sh (a .harness/ setting with
  no .example): expected no 'new-flag' in output, got: problem:
  .claude/skills/harness-scout/SKILL.md names '.harness/new-flag', which does
  not exist`.
- Green after, each in its own `TESTS_ONLY` run: `doctor_optin_by_structure`,
  `doctor_clean_install`, `doctor_lists_problems`, `cdpath_root_lookup`,
  `doctor_cannot_run`, `doctor_drift_cannot_run`, `doctor_drift_from_source`,
  `packet_listers_agree`, `script_conventions`, `script_conventions_more`
  (`doctor_in_terminal`: not applicable on this machine).
- `bash scripts/harness-check.sh` → `ok: harness-check passed`.
- Supervise fixes: `doctor_optin_by_structure` red by mutation (subfolder
  branch removed) and green after; `optin_settings_documented` red before the
  `.harness/README.md` fix (`.harness/deviation-scan`, `.harness/auto-lane`
  undocumented) and green after; details in the workpad.
- Independent `harness-supervise`: not clean on ca42f1b (subfolder branch untested; the shape rule hid `.harness/` name typos); fixed in 24c9b6a (case `optin_settings_documented`, harness repository only) and e062e42 (prefix typo); re-check clean after e062e42. `human_review → merging` approved by the orchestrator under the user's go-ahead.
- Orchestrator final pass: Git Bash `validate.sh quick` on 5c593a9: 199 passed, 5 n/a, shellcheck clean; `bash scripts/wsl-gate.sh quick` on 5d2a98f: 192 passed, 12 n/a; pushed bf52742..5d2a98f; Linux CI run 51922853916: 202 passed, 2 n/a.
