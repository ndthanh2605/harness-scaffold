# US-043 Gate Messages Have Cases

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Weak proof (the story exists to close it). No hard gate: the cases add proof,
and a gate change is allowed only where a message cannot be printed as written, without
accepting anything the gate refuses today.

## Product Contract

Every message that a gate script prints to report a problem is printed by at least one
case of `tests/run.sh`, or is on a short list that says why no case can print it. A full
run of `tests/run.sh` fails when a message is neither.

Backlog: "Gate Messages No Test Ever Triggers". The human chose the full scope in chat on
2026-12-18: cases for every reachable message, the accepted list, the trace mode, and gate
fixes where a message turns out to be broken.

## Relevant Product Docs

- `docs/HARNESS.md` (the L0 tier: the checks the gate runs)
- `scripts/README.md` (`tests/run.sh`)

## Acceptance Criteria

- AC1: A recount on the code at the story's start lists the messages no case prints,
  per script, in the workpad.
- AC2: Each such message gets a case, or an entry in `UNTESTED_MESSAGES` in
  `tests/run.sh` with the reason no case can print it.
- AC3: A full run of `tests/run.sh` traces the gate scripts and fails, naming file, line
  and text, when a message is printed by no case and not listed; it also fails on a listed
  entry that a case prints, or that names no message. Runs with `TESTS_ONLY` skip the check.
- AC4: A message that cannot be printed as written is fixed in the gate, so that the same
  input is still refused.
- AC5: The workpad records what the trace adds to the run's time.

## Design Notes

- The trace: `BASH_ENV` names a file that turns on `set -x` with `BASH_XTRACEFD` and a
  `PS4` of `+<file>:<line>: `, only in a bash whose `$0` is a gate script. A message has
  been printed when the trace shows its print function called on its line.
- A message is a call of the script's print function: `fail`/`err` (`validate.sh`),
  `viol`/`warn` (`harness-check.sh`), `fail` (`new-story.sh`), `fail`/`usage`
  (`story-worktree.sh`), `fail`/`warn_stop` (`install-harness.sh`), `note`
  (`deviation-scan`). `secret-scan.sh`, `commit-lint.sh` and `deviations.sh` print
  another way and are left out, as in the backlog item.
- `WINDOWS_ONLY_MESSAGES` lists the messages only a run on Windows can print; elsewhere
  they are not asked for, on Windows they are.
- Limit: the trace sees messages, not each rule behind one message, and not the messages
  that awk prints.

## Invariants & Flex

- `[INVARIANT]` No gate accepts an input it refuses today.
- `[INVARIANT]` The accepted list stays short, and each entry says why.
- `[FLEX]` Case names, how cases group messages, the wording of the trace's output.

## Declared Files

```files
tests/run.sh
scripts/install-harness.sh
scripts/README.md
docs/stories/US-043-gate-messages-have-cases.md
docs/stories/US-043-gate-messages-have-cases.workpad.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | new cases in `tests/run.sh`; for each, the message's condition broken once to see the case fail; `bash scripts/validate.sh quick` |
| Integration | the trace check proven by hand on a copy: an unlisted message, a stale entry |
| E2E | none |
| Platform | Git Bash; WSL Debian; Linux CI after the push |
| Release | none |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`): record in the workpad
`## Deviations` when an acceptance criterion, its proof method, or the declared file
list has to change.

## Harness Delta

The change is the delta.

## Workpad

Execution state lives in `docs/stories/US-043-gate-messages-have-cases.workpad.md`.

## Evidence

`bash scripts/validate.sh quick` on Git Bash with shellcheck: 111 of 111 cases, the message
trace clean (5m50s). WSL Debian: 109 passed, 2 not applicable, trace clean. Recount at
8ad2f6d: 50 of 126 messages printed by no case; now each has a case (43, every one caught
by a mutation that removes it), is on the accepted list (6), or was removed as unreachable
(1). The check fails on an unlisted message and on a stale entry, proven on copies.
Details: the workpad `## Notes`.

Pushed: 0a8c09d..bc25a83 to origin/main on 2026-12-23. Linux CI run 51248456999 green.
