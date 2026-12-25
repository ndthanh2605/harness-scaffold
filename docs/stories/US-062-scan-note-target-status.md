# US-062 The Deviation-Scan Note Names Its Target Status

## Status

human_review

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

Every shipped message that tells the agent to change a story's status names a
target that `docs/HARNESS.md` → `### State Machine` allows from the status the
message fires on. This covers the `note` lines of `.harness/deviation-scan.example`
and the closing line of `scripts/new-story.sh`, not only the `viol`/`warn` lines of
`scripts/harness-check.sh` that US-056 checks.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "A Deviation-Scan Note Names No Target Status"
- `docs/HARNESS.md` → `### State Machine`
- `docs/ROADMAP.md` → Phase 9
- `docs/stories/US-056-gate-hints-allowed-transitions.md` (the case this widens)

## Acceptance Criteria

- AC1: The `.harness/deviation-scan.example` note for several in_progress stories
  names its target: "Move all but one to blocked" (today "Move all but one out of
  in_progress", which names no target, so an agent can pick the forbidden `todo`).
- AC2: The `scripts/new-story.sh` closing line names the status the new story has
  (`todo`) next to "Set Status to in_progress", so the hint states both ends of the
  change.
- AC3: `case_status_hints_follow_state_machine` scans `scripts/harness-check.sh`
  (`viol`/`warn`), `.harness/deviation-scan.example` (`note`) and
  `scripts/new-story.sh` (`log`), and understands the phrases "move all but one
  (back) to `<s>`", "set Status to `<s>`", "`<n>` stories are `<s>`" and
  "status is `<s>`". Run before the AC1 fix, it fails on the old deviation-scan note;
  after the fix it passes, and the old note put back in a copy is still caught.
- AC4: The changed messages keep a case that prints them (US-043 rule);
  `docs/TEST_MATRIX.md` has a row.

## Design Notes

- The checker takes the table and then any number of files; output lines name the
  file, so one call covers all three scripts.
- From-status forms added: "`<n>` stories are `<s>`" (deviation-scan) and the
  looser "status is `<s>`" (new-story). Targets added: "move all but one to `<s>`"
  and "set Status to `<s>`", with a leading capital allowed.
- The high-risk line of `scripts/new-story.sh` says "set Status when work starts"
  with no target; it names no change, so the case does not see it.

## Invariants & Flex

- `[INVARIANT]` No gate or script changes what it accepts or rejects; only message
  text changes.
- `[INVARIANT]` The State Machine table in `docs/HARNESS.md` is not edited.
- `[FLEX]` Wording of each message, the parsing approach, the case name.

## Declared Files

```files
docs/stories/US-062-scan-note-target-status.md
docs/stories/US-062-scan-note-target-status.workpad.md
.harness/deviation-scan.example
scripts/new-story.sh
tests/run.sh
docs/TEST_MATRIX.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | AC3 case, shown failing on the old note and passing after the fix |
| Integration | `harness-check` green on this repo's packets |
| E2E | — |
| Platform | Windows (Git Bash); CI on Linux runs the quick rung |
| Release | `bash scripts/validate.sh quick` (deferred to the orchestrator's final pass) |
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

Execution state lives in `docs/stories/US-062-scan-note-target-status.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

2026-12-25, Windows (Git Bash). Targeted checks only; harness-check and the quick
rung are deferred to the final orchestrator pass.

- AC3 red first: with the widened case and the old messages,
  `TESTS_ONLY="status_hints_follow_state_machine" bash tests/run.sh` failed with
  `.harness/deviation-scan.example: line 128: the hint names no status to move to` and
  `scripts/new-story.sh: line 87: the hint does not name the status it fires on`.
- AC1, AC2: after the two message fixes the same case passes; it also puts each old
  message back in a copy and sees each failure. The US-056 checks still pass.
- AC4: `status_hints_follow_state_machine`, `status_gate_pending_in_review`,
  `deviation_scan_main_workpad_base` (prints the changed note): 3/3. Neither changed
  line moved, so the message trace keys still match. shellcheck clean on the three
  changed scripts. Matrix row US-062.
