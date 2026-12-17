# US-041 The Open-Deviation Gate Reads Entries, Not Text

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Existing behavior (what `harness-check.sh` accepts on `done` stories), Public
contracts (the same gate runs in every consumer). The hard gate "removing or weakening a
validation requirement" is narrowed by the human's approval of this item: the gate may
stop failing only on text that is not a deviation entry (AC2), and fails on more real
entries than before (AC1).

## Product Contract

`harness-check.sh` fails a `done` story when its workpad holds an open deviation entry,
however the status is worded, and does not fail because the workpad talks about one.

Backlog: "Open-Deviation Gate Matches Text, Not Entries".

## Relevant Product Docs

- `docs/HARNESS.md` ("Plan Deviation Protocol", the L0 tier)
- `scripts/README.md` (`deviations.sh`)

## Acceptance Criteria

- AC1: An entry that `scripts/deviations.sh` lists as `open` fails the gate, including
  `(status: open, lead decision ...)`.
- AC2: These do not fail it: prose outside `## Deviations` that quotes `(status: open)`;
  an entry inside a closed HTML comment or a closed code fence; text under an entry whose
  heading says `ratified`; the template placeholder `(status: open | ratified)`.
- AC3: What fails today and may be an entry still fails: an entry that is not a `### D<n>`
  heading (`- D3 (status: open)`, `#### D2 ...`), a heading with two statuses, a status
  on a line below its heading, any open status inside `## Deviations`, and an entry
  hidden by a comment or fence that is never closed.
- AC4: Replayed on every committed workpad version of this repository and the three
  consumers, each version whose result changes is explained.

## Design Notes

- The rules live in the awk pass that `harness-check.sh` already makes. Calling
  `deviations.sh` would not do: it only warns about an entry it cannot read, which this
  gate must fail. A case runs both on the same workpads, so that they cannot drift apart.

## Invariants & Flex

- `[INVARIANT]` No workpad that fails today passes, except for text that is not an entry.
- `[INVARIANT]` In doubt, the gate fails.
- `[INVARIANT]` `scripts/deviations.sh` does not change.
- `[FLEX]` The awk code, the wording of the message.

## Declared Files

```files
scripts/harness-check.sh
scripts/README.md
tests/run.sh
docs/HARNESS.md
docs/stories/US-041-deviation-gate-reads-entries.md
docs/stories/US-041-deviation-gate-reads-entries.workpad.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | new cases in `tests/run.sh`, red first, each rule killed by a mutation; `bash scripts/validate.sh quick` |
| Integration | old and new gate compared on every committed workpad version of the four repositories |
| E2E | none |
| Platform | Git Bash; mawk on WSL Debian; Linux CI after the push |
| Release | none |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`): record in the workpad
`## Deviations` when an acceptance criterion, its proof method, or the declared file
list has to change.

## Harness Delta

The change is the delta.

## Workpad

Execution state lives in `docs/stories/US-041-deviation-gate-reads-entries.workpad.md`.

## Evidence

`bash scripts/validate.sh quick`: 103 of 103 cases, shellcheck clean, no skip. Old and new
gate on all 555 committed workpad versions of the four repositories: 11 change. Eight
(DienChan) hold a real open deviation that the old gate passed; three (this repository)
only quote the text. With the new gate, the current stories of all three consumers pass.
Mutations and limits: the workpad `## Notes`.

Pushed: cc65137..46f161d to origin/main on 2026-12-17. Linux CI run 50082314331 green.
