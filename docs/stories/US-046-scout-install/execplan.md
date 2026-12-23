# US-046 Scout Install — Exec Plan

## Status

in_progress

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Workpad

Execution state lives in `docs/stories/US-046-scout-install/workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/high-risk-story/workpad.md`
with this bundle; the agent fills it in at the `todo → in_progress` transition.

## Goal

A consumer repository can turn on search enrichment with one installer option,
without risk to the settings it already has.

## Acceptance Criteria

- AC1: Without `--with-scout`, an install or update of a repository that has no scout
  writes and prints nothing about it.
- AC2: `--with-scout` installs both scout files and registers the hook once, in a new
  install and with `--merge`, `--override`, `--force` and `--update`.
- AC3: Everything else in an existing `.claude/settings.json` is kept, the file is
  backed up first, and a second run changes nothing.
- AC4: When the file cannot be merged, or no Python 3.9+ works, the installer stops
  before its first write and says what to do.
- AC5: `--update` refreshes installed scout files and never edits `settings.json`
  unless `--with-scout` is given.
- AC6: The installer downloads nothing for scout. It reports active, or what is
  missing with the command that fixes it.
- AC7: The registered hook never makes a tool call fail or print an error: not
  without Python, the pack, the grammars or the script itself.
- AC8: `--dry-run` reports the scout steps and writes nothing.

## Scope

In scope:

- The installer option, the wrapper script, the `settings.json` merge, their cases,
  and the documents that describe the installer.

Out of scope: see `overview.md` → Non-Goals.

## Invariants & Flex

- `[INVARIANT]` Opt-in: only `--with-scout` turns the hook on.
- `[INVARIANT]` `settings.json` is backed up, only one entry is added, and it is never
  written when it cannot be parsed and merged without loss.
- `[INVARIANT]` The installer and the hook download nothing.
- `[INVARIANT]` `--update` touches scout only where it is installed.
- `[INVARIANT]` The hook exits 0 in every degraded state.
- `[FLEX]` Function names, log wording, the timeout value, how the wrapper finds
  Python.

## Declared Files

```files
scripts/install-harness.sh
scripts/scout-hook.sh
scripts/scout-enrich.py
scripts/README.md
tests/run.sh
README.md
.gitattributes
docs/ADOPTION.md
docs/HARNESS_BACKLOG.md
docs/ROADMAP.md
docs/TEST_MATRIX.md
docs/GARDEN_LEDGER.md
docs/decisions/0011-scout-hook-is-opt-in.md
docs/decisions/README.md
docs/stories/US-046-scout-install/overview.md
docs/stories/US-046-scout-install/design.md
docs/stories/US-046-scout-install/execplan.md
docs/stories/US-046-scout-install/validation.md
docs/stories/US-046-scout-install/workpad.md
```

## Risk Classification

Risk flags: public contracts (installer options), existing behavior (installer),
cross-platform, external systems (the pack's grammars come from GitHub).

Hard gates: none. The human approved the opt-in, the merge rules, "download nothing"
and the update rule on 2026-12-23, before this packet was written.

## Work Phases

1. Wrapper script and its cases.
2. Merge of `settings.json` and its cases.
3. Installer option, update rule, status, and their cases.
4. Real session, timing, mutants, both platforms.
5. Documents and the decision record.

## Stop Conditions

Pause for human confirmation if:

- Product behavior is ambiguous.
- Data migration or deletion risk appears.
- Validation requirements need to be weakened.
- Architecture direction changes.

Additionally, stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) —
record in the workpad `## Deviations`, do not silently work around — when a
planned interface/dependency/data model must change, the work needs a file not in
`## Declared Files`, an AC's proof method must change, or the only way to pass is
a workaround / suppressed warning.

