# US-057 Every Script Ships

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

- US-056 (same files: `scripts/harness-check.sh`, `tests/run.sh`)

## Product Contract

A file added under `scripts/` cannot go unshipped unnoticed. `harness-check`
fails when a tracked file in `scripts/` is in neither the install manifest heredoc
of `scripts/install-harness.sh`, nor `SCOUT_FILES`, nor an explicit exclusion list
kept next to `local_only_skills` in `scripts/harness-check.sh`. The message says
which file and the three ways to settle it.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "A New Script Can Go Unshipped Unnoticed"
- `docs/GARDEN_LEDGER.md` → `manifest-list-in-prose`
- `docs/ROADMAP.md` → Phase 8

## Acceptance Criteria

- AC1: The manifest drift block in `scripts/harness-check.sh` checks every file
  under `scripts/` against the manifest sources, `SCOUT_FILES` (read from
  `scripts/install-harness.sh`, not copied), and a `local_only_scripts` list.
  On this repo it passes with no new exclusions unless a file is truly local-only,
  in which case the workpad says why.
- AC2: A `tests/run.sh` case adds an unlisted script in a fixture copy and sees the
  new violation, with the file named; listing it in the manifest, or in
  `local_only_scripts`, makes it pass. The new message has its case (US-043 rule).
- AC3: `bash scripts/validate.sh quick` is green; `docs/TEST_MATRIX.md` has a row;
  the backlog item moves to the archive as done; `docs/ROADMAP.md` Phase 8 is ticked.

## Design Notes

- Reuse `manifest_entries` from the existing block. Use `git ls-files scripts/` when
  in a git work tree, else a `find`, so fixture copies without git still work: check
  how the skill-directory half of the block lists files and do the same.
- `SCOUT_FILES` is one array line in `scripts/install-harness.sh`; parse that line
  rather than sourcing the installer.

## Invariants & Flex

- `[INVARIANT]` The existing skill-directory checks keep their messages and behaviour.
- `[INVARIANT]` No change to what `install-harness.sh` installs.
- `[FLEX]` Variable names, message wording, case name.

## Declared Files

```files
docs/stories/US-057-every-script-ships.md
docs/stories/US-057-every-script-ships.workpad.md
scripts/harness-check.sh
tests/run.sh
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | AC2 case: unlisted script fails, listed or excluded passes |
| Integration | `harness-check` green on this repo |
| E2E | — |
| Platform | Windows (Git Bash); CI on Linux runs the quick rung |
| Release | `bash scripts/validate.sh quick` green |
| Model/Property | — |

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

Also stop if the check finds a script that should ship but does not: shipping it
changes the installer, which this story does not declare.

## Harness Delta

None yet.

## Workpad

Execution state lives in `docs/stories/US-057-every-script-ships.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

2026-12-24, Windows (Git Bash).

- AC1: `scripts/harness-check.sh` (`2742313`, `b7e44f2`). After the skill checks,
  every tracked file under `scripts/` (`git ls-files -- scripts` in a git work tree,
  `find` outside one) must be a manifest source, a `SCOUT_FILES` entry (read from its
  line in `scripts/install-harness.sh`, not copied), or in the new
  `local_only_scripts` list, which holds only `scripts/install-harness.sh` (it runs
  from this repository and does not install itself). On this repo: `harness-check
  passed — 58 story packet(s) validated, no violations`. The block stays inside
  `if [ -f scripts/install-harness.sh ]`, so consumers, which have no installer, are
  not checked (supervise confirmed it on a fixture and on DienChan's layout).
- AC2: `case_manifest_script_not_shipped` (`tests/run.sh`): a tracked, unlisted
  `scripts/x.sh` fails with "'scripts/x.sh' is not installed downstream" and the
  installer itself is not flagged; an untracked `scripts/__pycache__/a.pyc` is not
  flagged; listed in the manifest heredoc or in `local_only_scripts` the script
  passes; `scripts/scout-hook.sh` dropped from `SCOUT_FILES` fails while
  `scripts/scout-enrich.py` is still read; with `.git` removed the `.pyc` is flagged
  (the `find` path). With the listing forced back to `find` only (the first
  supervise finding) the case fails on the `__pycache__` assertion. The new message
  is printed by that case, so the message trace of the full run is clean.
- AC3: `bash scripts/validate.sh quick` on `b7e44f2`: harness-check passed, 145/145
  cases, shellcheck clean, real 7m33.7s. Matrix row US-057 (`2742313`, `b7e44f2`). The backlog
  archive and the ROADMAP tick go in the `done` commit, as in US-056.
- Pushed: 6992305..8982ca0 to origin/main on 2026-12-25, after `validate.sh quick`
  (145/145) and `secret-scan` on `8982ca0`. Linux CI run 51636249716 is green.
  Backlog item archived, ROADMAP Phase 8 US-057 ticked, ledger rows
  `manifest-list-in-prose` (fix extended) and `contract-vs-impl-file-set` (new), in the `done` commit.
