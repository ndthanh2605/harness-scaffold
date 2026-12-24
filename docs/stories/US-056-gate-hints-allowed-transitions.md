# US-056 Gate Hints Allowed Transitions

## Status

in_progress

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

When a `scripts/harness-check.sh` message tells the agent to change a story's
status, the change it names is one that `docs/HARNESS.md` → `### State Machine`
allows from the story's current status. An agent that follows a fix hint never
makes a status change the harness forbids. A test reads the State Machine table,
so a hint that drifts from it later fails the quick rung.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "A Gate Fix Hint Names a Transition the State
  Machine Does Not Have"
- `docs/HARNESS.md` → `### State Machine`
- `docs/ROADMAP.md` → Phase 8

## Acceptance Criteria

- AC1: The Pending Evidence arm gives each status a hint the State Machine allows:
  `human_review` → `rework`; `merging` → `blocked`. Today both read "move the story
  back to in_progress", which neither status allows.
- AC2: The other status hints in `scripts/harness-check.sh` that name a change the
  table does not have are fixed the same way: the missing in_progress workpad
  (today "move the story back to todo"), and the open deviation and Pending
  Evidence on a `done` story (today "move the story out of done"; `done` leaves
  only by `any → blocked`).
- AC3: A `tests/run.sh` case parses the `From | To` rows of the State Machine table
  in `docs/HARNESS.md` (with `any` expanded to every status) and every status-change
  phrase in the `scripts/harness-check.sh` messages, and fails when a phrase names a
  change the table lacks for the status its message fires on. Breaking one hint back
  to the old text makes the case fail; restored, it passes.
- AC4: The changed messages keep a case that prints them (US-043 rule);
  `bash scripts/validate.sh quick` is green; `docs/TEST_MATRIX.md` has a row; the
  backlog item moves to the archive as done; `docs/ROADMAP.md` Phase 8 is ticked.

## Design Notes

- The status a message fires on comes from its `case` arm or `if` test. Where one
  message serves several statuses, split it so each names an allowed change.
- Phrases to match: "move the story (back) to `<status>`" and "move the story out of
  `<status>`". The case lists the phrase forms it understands; a status-change hint in
  another form is out of scope and noted in the workpad if found.
- The evidence warning ("move the story to rework" from `human_review`) is already
  allowed and must pass the new case unchanged.

## Invariants & Flex

- `[INVARIANT]` No gate changes what it accepts or rejects; only message text changes.
- `[INVARIANT]` The State Machine table in `docs/HARNESS.md` is the source of truth
  and is not edited by this story.
- `[FLEX]` Wording of each hint, the parsing approach in the case, case name.

## Declared Files

```files
docs/stories/US-056-gate-hints-allowed-transitions.md
docs/stories/US-056-gate-hints-allowed-transitions.workpad.md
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
| Unit | AC3 case in `tests/run.sh`, shown failing on a reverted hint and passing restored |
| Integration | `harness-check` green on this repo's packets |
| E2E | — |
| Platform | Windows (Git Bash); CI on Linux runs the quick rung |
| Release | `bash scripts/validate.sh quick` green |
| Model/Property | — (the case checks hints against the table; the table itself is not modelled) |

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

Also stop if a fix seems to need a new State Machine transition: that is an L3
decision for the human.

## Harness Delta

None yet.

## Workpad

Execution state lives in `docs/stories/US-056-gate-hints-allowed-transitions.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

Pending.
