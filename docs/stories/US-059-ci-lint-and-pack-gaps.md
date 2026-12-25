# US-059 CI Lint and Pack Gaps

## Status

in_progress

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None.

## Product Contract

This repository's Linux CI (`.github/workflows/quick.yml`) lints with the same
shellcheck version as the local quick rung, so a lint that passes locally passes in
CI. The version is named once, in `.harness/quick`; CI downloads that release and
checks its SHA-256, and a local shellcheck of another version still lints but makes
the rung end `passed with 1 skipped check(s)` with a line naming the pinned version.

CI also fails the run when any `tests/run.sh` case prints `n/a` for a reason that
is not on a short allowlist of reasons that hold on every Linux runner (today only
"junctions exist only on Windows"). A case that needs the tree-sitter pack or
Python, such as `python_streams_code_page`, can no longer go `n/a` on CI with the
run green, whatever its name.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "Local and CI Shellcheck Versions Differ"
- `docs/HARNESS_BACKLOG.md` → "CI Does Not Flag a Python Stream Case That Went n/a"
- `docs/ROADMAP.md` → Phase 9, Working Notes (shellcheck versions)

## Acceptance Criteria

- AC1: `.harness/quick` holds the one pinned shellcheck version
  (`SHELLCHECK_PIN="0.12.0"`). `quick.yml` reads it from there, downloads
  `shellcheck-v<pin>.linux.x86_64.tar.xz` from the koalaman/shellcheck release,
  checks the SHA-256 written in the workflow, and puts it first on `PATH`; the
  "Tool versions" step prints it. A pin bumped without a new checksum fails the
  download step.
- AC2: With a local shellcheck whose version differs from the pin, `.harness/quick`
  still lints and prints `skip: shellcheck <v> is not the pinned <pin> (CI lints
  with <pin>)` after the suite; with the pinned version it prints no such line.
- AC3: The CI step fails on any `^n/a: <case>: <reason>` line of the quick log whose
  reason is not on the allowlist, and lists those lines. Shown on a log where
  `python_streams_code_page` (a non-`scout_` case) is `n/a` for a pack reason: the
  check fails; on the log of CI run 51718673266 (two junction `n/a` lines only): the
  check passes.
- AC4: `docs/TEST_MATRIX.md` has a row; the ROADMAP Working Notes bullet on
  shellcheck versions names the pin. The backlog items, the ROADMAP tick and the
  archive move go in the `done` commit.

## Design Notes

- Pin 0.12.0, not CI's current 0.11.0: it is the latest release and the version
  the Windows dev machine already has (winget), so local lint needs no reinstall;
  `main` lints clean with it. Decided by the orchestrator's go-ahead.
- The SHA-256 lives in the workflow, because it is per platform asset; `.harness/quick`
  holds only the version. The checksum was read from the downloaded asset and
  matches the `digest` GitHub reports for it.
- The `n/a` check is deny-by-default (an allowlist of reasons), not a list of case
  names that need the pack: a new pack case, or a renamed one, is covered without
  editing the workflow. A new Windows-only case turns CI red until its reason is
  added to the allowlist, which is the visible failure we want.
- `skipped: n/a: ...` lines that `validate.sh` repeats in its summary do not match
  the `^n/a: ` anchor.

## Invariants & Flex

- `[INVARIANT]` The quick rung never fails only because the local shellcheck
  version differs from the pin (it reports it).
- `[INVARIANT]` No change to `tests/run.sh`.
- `[FLEX]` Wording of messages; where the allowlist sits in the workflow.

## Declared Files

```files
docs/stories/US-059-ci-lint-and-pack-gaps.md
docs/stories/US-059-ci-lint-and-pack-gaps.workpad.md
.github/workflows/quick.yml
.harness/quick
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | AC2 shown with a stub shellcheck of another version in a scratch copy of `.harness/quick`; AC3 shown by running the step's check on a recorded and a fabricated log |
| Integration | — |
| E2E | — |
| Platform | Linux: the first CI run after the push prints `version: 0.12.0` and stays green |
| Release | `bash scripts/validate.sh quick` green (deferred to the orchestrator's final pass) |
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

## Harness Delta

None yet.

## Workpad

Execution state lives in `docs/stories/US-059-ci-lint-and-pack-gaps.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

Pending.
