# US-080 Shipped Files Cite No Repo-Local Story IDs

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None.

## Product Contract

A story ID of this repository means nothing in a consumer repo, yet shipped files
cited them (the scout skill, `harness-check.sh`, `scripts/README.md`,
`deviations.sh`, and a few one-off example IDs), and nothing stopped a new one.
After this story `harness-check.sh` fails, where the installer exists, when a
shipped file cites one: a manifest source, a `SCOUT_FILES` script, or the managed
block of `CLAUDE.md`. The example IDs `US-001` and `US-007`, which the templates
and docs already use, pass. The existing citations are reworded or moved to an
example ID. Backlog: "Shipped Files Cite This Repository's Story IDs".

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` ("Shipped Files Cite This Repository's Story IDs")
- `docs/HARNESS.md` (the L0 rule list, next to the decision-record rule)

## Acceptance Criteria

- AC1: `harness-check.sh` prints `FAIL: <file>:<line>: cites story ID '<ID>' of
  this repository ...` and exits 1 when a manifest source (a doc or a script,
  `scripts/list-packets.sh` included) or the `CLAUDE.md` HARNESS block names a
  `US-<n>` that is not `US-001` or `US-007`.
- AC2: `US-001`, `US-007` (also as `E07-US-007`), a word that only ends in `US-`
  (`BUS-123`), a file that does not ship, and `CLAUDE.md` outside its block pass.
- AC3: no shipped file cites a story ID of this repository; each citation is
  reworded without losing its meaning, or its example moved to `US-001`/`US-007`.
- AC4: case `story_id_citation` in `tests/run.sh` proves AC1 and AC2 and is in
  `ALL_CASES`; its new `viol` line is printed by the case, so the message trace
  needs no new entry.

## Design Notes

- The rule sits beside the decision-record rule in the install-manifest block of
  `harness-check.sh`, so it runs only where `scripts/install-harness.sh` exists
  (this repository): a consumer's shipped copies may cite its own stories.
- Same file set as the decision rule (manifest sources, the managed block of
  `CLAUDE.md`) plus `SCOUT_FILES`, which ship with `--with-scout`.
- Pattern `(^|[^[:alnum:]_])US-[0-9]+` (no `\b`, as the decision rule); the
  allowlist is a space-padded string tested with `case`, no subprocess.
- Allowlist kept to two IDs; the one-off examples (`US-011`, `US-012`, `US-014`,
  `US-01 ≠ US-010`) were moved to `US-007` or reworded rather than allowlisted, so
  an old real ID cannot slip through as an "example".

## Invariants & Flex

- `[INVARIANT]` Consumers are not checked: the rule is inside the
  `[ -f scripts/install-harness.sh ]` block.
- `[INVARIANT]` Edits to `scripts/*.sh` and `scripts/README.md` touch only the
  lines that cite an ID (US-079 rewrites convention comments in parallel).
- `[FLEX]` Message wording; the case's fixture text.

## Declared Files

```files
scripts/harness-check.sh
scripts/README.md
scripts/deviations.sh
.claude/skills/harness-scout/SKILL.md
.harness/deviation-scan.example
docs/FEATURE_INTAKE.md
docs/HARNESS.md
docs/templates/seed/stories/README.md
docs/stories/README.md
tests/run.sh
docs/stories/US-080-no-repo-story-ids.md
docs/stories/US-080-no-repo-story-ids.workpad.md
docs/TEST_MATRIX.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | case `story_id_citation` passes; a full `tests/run.sh` has a clean message trace |
| E2E | `bash scripts/validate.sh quick` (harness-check passes on this repository) |
| Platform | Git Bash and Linux CI |
| Release | n/a |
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

- Made: an L0 rule against repo-local story IDs in shipped files; the existing
  citations cleaned.
- Learned: one-off example IDs drift toward real IDs; two fixed examples suffice.
- Proposed: none.

## Workpad

Execution state lives in `docs/stories/US-080-no-repo-story-ids.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Rule in `scripts/harness-check.sh`; citations cleaned in the shipped files;
  case `story_id_citation` written in `tests/run.sh` and listed in `ALL_CASES`.
  Not run in the authoring session (speed mode). Red-before (post-landing
  review): the case fails on the parent's `harness-check.sh` and passes on `main`.
  A scout-file step was added after the review (it fails when the rule skips
  `SCOUT_FILES`). Details: `docs/stories/US-080-no-repo-story-ids.workpad.md` →
  `## Backfill review (2026-12-25)`.
