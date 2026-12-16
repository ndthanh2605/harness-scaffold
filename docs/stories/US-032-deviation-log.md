# US-032 Deviation Log

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Public contracts (a new script shipped to consumers), Existing
behavior (the install manifest and docs change). No hard gate: the script only
reads. Scope decided by the human on 2026-12-14: a bash script, no
`harness-cli` and no new language (decision 0006 stays).

## Product Contract

`bash scripts/deviations.sh` lists every plan deviation recorded in the
workpads of the current tree, across all stories, and can be narrowed by
story, status and invariant. Today that history can only be read one workpad
at a time.

Backlog: "Queryable Deviation Log Across Stories".

## Relevant Product Docs

- `docs/HARNESS.md` → `### Plan Deviation Protocol`
- `docs/decisions/0010-worktree-per-story.md` (Follow-Up)
- `docs/stories/README.md` (where packets and workpads live)

## Acceptance Criteria

- AC1: With no option, every real deviation entry in every workpad is listed
  once, with its story ID (with the epic in front for an epic story), entry
  number, status, title, `Crosses invariant` text and workpad path. The last
  line gives the number of entries, how many are open and how many are
  unknown, and the number of warnings when there are any. The workpad records
  an independent count on this repo that matches.
- AC2: All four workpad locations are read: `docs/stories/*.workpad.md`,
  `docs/stories/<ID>-<slug>/workpad.md`, and the same two under
  `docs/stories/epics/E*/`.
- AC3: `--status open|ratified`, `--story <ID>` (`US-007` or `E07-US-007`) and
  `--invariant <text>` (plain text, case ignored) filter the list and combine.
  `US-007` matches that ID in every epic. `US-03` does not match `US-031`.
- AC4: Entries inside HTML comments and fenced code blocks are not listed. One
  or more spaces before `(status:`, text after it, CRLF files, titles with
  backticks, dashes and parentheses, and fields that wrap over several lines
  are all read correctly.
- AC5: An entry whose status is missing or not `open`/`ratified` is listed as
  `unknown`, never dropped; so is one whose heading holds more than one
  `(status: ...)`. A missing `Crosses invariant` field is shown as missing,
  and `Invariant crossed:` is read like `Crosses invariant:`. A deviation the
  script cannot read is not dropped silently: a warning naming the workpad
  is printed when a `## Deviations` section mentions `D<n>` or `status:` but
  yields no entry, when a heading looks like an entry but is not `### D<n>`,
  and when a workpad ends inside an open comment or fence.
- AC6: No match, or no workpad at all, exits 0 and says so. Wrong usage exits
  2. Warnings go to stderr, are shown for the workpads `--story` selects even
  when no entry matches, and leave the exit code at 0. The script writes
  nothing.
- AC7: The help text says the log covers only the current tree: deviations of
  a story that has not landed are on its own branch.

## Design Notes

- Commands: `bash scripts/deviations.sh [--status open|ratified] [--story <ID>]
  [--invariant <text>]`, `-h|--help`.
- One awk pass over all workpads, not a process per file: forks are slow on
  Git Bash. Stay within bash 3.2 and the gawk/mawk/BSD awk common subset.
- This is a report, not a gate. The gates already exist: `harness-check.sh`
  fails an open deviation on a `done` story, and `deviation-scan` catches
  undeclared files and markers.

## Invariants & Flex

- `[INVARIANT]` The options, their combination and the exit codes in AC3 and AC6.
- `[INVARIANT]` Read-only, bash and POSIX tools only, no durable store.
- `[INVARIANT]` No existing gate changes what it accepts or rejects.
- `[INVARIANT]` Proof: cases in `tests/run.sh`, each rule killed by a mutation
  confirmed to be applied, plus the count in AC1.
- `[FLEX]` Output layout, as long as it holds every field in AC1 and one entry
  is easy to find with `grep`. Awk structure and case names.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

```files
.gitattributes
scripts/deviations.sh
scripts/install-harness.sh
scripts/README.md
tests/run.sh
README.md
docs/HARNESS.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
docs/ROADMAP.md
docs/stories/US-032-deviation-log.md
docs/stories/US-032-deviation-log.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | New `deviations_*` cases in `tests/run.sh`, each killed by a mutation of the rule it covers |
| Integration | `validate.sh quick` with shellcheck on `PATH`; the real run on this repo matches an independent count; a fresh install contains the script |
| E2E | |
| Platform | Git Bash, WSL Debian, and Linux CI `quick.yml` green |
| Release | |
| Model/Property | Not needed: no state machine or protocol |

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

- Replaces the `harness-cli` future option in `docs/HARNESS.md` with a script
  consumers receive.

## Workpad

Execution state lives in `docs/stories/US-032-deviation-log.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Pushed `03c60f0..f7e10c8` to origin/main on 2026-12-16. Linux CI `quick` run
  49699905103 green on `f7e10c8`.
- `validate.sh quick` on Git Bash with shellcheck: 77 cases, passed (after the rebase
  onto US-033).
- The list matches an independent count entry by entry: 27 entries here, 98 in a
  copy of DienChan, where it also warns about the two entries it cannot read.
- Mutations 56/56, 32/32 and 12/12 killed. Supervised twice; the last fix was
  checked by the main session.
