# US-079 Shipped-Script Conventions as an L1 Check

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None.

## Product Contract

The shipped scripts follow two conventions that lived only in comments copied
into seven files: start no process where a bash builtin will do (each process is
slow on Git Bash), and keep bash 3.2 syntax in a script that claims it. Neither
was checked: four scripts still forked `$(dirname "$0")` below that comment, and
an installer change once needed bash 4.2 unnoticed. After this story the
conventions are stated once, in `scripts/README.md` ("Shell Conventions"), each
script keeps at most a one-line pointer, and the quick rung fails on
`$(dirname`/`$(basename` in `scripts/*.sh` and `.harness/*.example`, and on bash 4
syntax in any of those files that claims bash 3.2. Backlog: "Shipped-Script
Conventions Live Only in Comments".

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` ("Shipped-Script Conventions Live Only in Comments")
- `scripts/README.md` ("Shell Conventions")
- `docs/HARNESS.md` (Exit codes)

## Acceptance Criteria

- AC1: `tests/script-conventions.sh [<root>]` reports `<file>:<line>:` for each
  non-comment `$(dirname` or `$(basename` in `scripts/*.sh` and
  `.harness/*.example`, and for each line of bash 4 syntax (`declare`/`local`
  `-A -n -g -l -u`, `mapfile`, `readarray`, `coproc`, `${v,,}`, `${v^^}`, `|&`,
  `&>>`, `;;&`, `printf '%(...)T'`, negative subscripts, `${v@Q}`, `{fd}>`,
  `wait -n`, `$BASHPID`/`$EPOCHREALTIME`/`$EPOCHSECONDS`, `globstar`) in a file
  with the line `# Shell conventions: scripts/README.md (bash 3.2).`; exit 1 on a
  finding, 0 clean, 2 when it cannot run.
- AC2: `.harness/quick` runs it, and a finding fails the rung; shellcheck lints it.
- AC3: the existing violations are fixed: `validate.sh`, `new-story.sh`,
  `deviations.sh`, `harness-doctor.sh` and `.harness/deviation-scan.example` find
  the repository root with `${0%/*}`, as `harness-check.sh` already did.
- AC4: `scripts/README.md` states the conventions once; the copied comments in
  `deviations.sh`, `harness-check.sh`, `harness-doctor.sh`, `install-harness.sh`,
  `list-packets.sh` and `.harness/deviation-scan.example` are gone, and the files
  that run under bash 3.2 carry the claim line.
- AC5: case `script_conventions` proves each pattern is caught, a comment and an
  unclaimed file's bash 4 syntax are not, the shipped scripts pass, and the three
  could-not-run messages; the check is in `GATE_MESSAGES` and traced.

## Design Notes

- The check is repo-local (`tests/`, like `tests/run.sh`), so consumers do not
  get it; the conventions text in `scripts/README.md` does ship.
- A file claims bash 3.2 only by the exact pointer line, so the check never
  guesses from free text. Claimed: `deviations.sh`, `harness-doctor.sh`,
  `install-harness.sh`, `list-packets.sh`, `.harness/deviation-scan.example`
  (the files whose comments already claimed it). `harness-check.sh` and
  `secret-scan.sh` use associative arrays and do not claim it.
- One `grep -E` finds every candidate line; bash `=~` then names the first
  pattern that matches, so the check costs a handful of processes.
- `.harness/*.example` is included next to `scripts/*.sh`: the deviation-scan
  template ships and had the same `$(dirname` fork.

## Invariants & Flex

- `[INVARIANT]` No behaviour change in a shipped script: only how it finds the
  repository root (same folder) and comment lines.
- `[INVARIANT]` Edits to `scripts/harness-check.sh` and `scripts/README.md` are
  comment or prose only (a sibling story edits both).
- `[FLEX]` The pattern list, the check's file name and its messages.

## Declared Files

```files
tests/script-conventions.sh
tests/run.sh
.harness/quick
.harness/deviation-scan.example
scripts/README.md
scripts/deviations.sh
scripts/harness-check.sh
scripts/harness-doctor.sh
scripts/install-harness.sh
scripts/list-packets.sh
scripts/new-story.sh
scripts/validate.sh
docs/stories/US-079-script-conventions-check.md
docs/stories/US-079-script-conventions-check.workpad.md
docs/TEST_MATRIX.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | case `script_conventions` passes; a full `tests/run.sh` has a clean message trace |
| E2E | `bash scripts/validate.sh quick` (runs the check on the real tree, shellcheck lints it) |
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

- Made: an L1 check for the shell conventions; one statement of them in
  `scripts/README.md`.
- Learned: a convention kept as a copied comment drifted within one sweep.
- Proposed: none.

## Workpad

Execution state lives in `docs/stories/US-079-script-conventions-check.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- `tests/script-conventions.sh` and case `script_conventions` written, the case
  listed in `ALL_CASES`; not run in the authoring session (speed mode).
  Red-before (post-landing review): the case fails on the parent's scripts (5
  findings) and passes on `main`. Details:
  `docs/stories/US-079-script-conventions-check.workpad.md` → `## Backfill review (2026-12-25)`.
