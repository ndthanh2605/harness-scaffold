# US-045 Evidence Before Review

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Product Contract

A story packet in `human_review` or `merging` whose `## Evidence` still has a line
starting "Pending" fails `scripts/harness-check.sh`, as a `done` packet already
does (US-019). The human reviews the proof in the packet, not only in the
workpad. Ledger row `status-gate-prose` (supervise US-044).

## Relevant Product Docs

- `docs/GARDEN_LEDGER.md` row `status-gate-prose`
- `docs/HARNESS.md` → `### State Machine` (the `in_progress → human_review` gate)
- `docs/stories/US-019-status-gate-l0-check.md` (the `done` rule this extends)

## Acceptance Criteria

- AC1: `harness-check.sh` exits 1 for a normal packet or a high-risk `execplan.md`
  in `human_review` or `merging` whose `## Evidence` has a line starting
  "Pending" (every spelling the `done` rule reads), with one `FAIL:` line that
  names the file and the status and says how to fix it.
- AC2: `todo`, `in_progress`, `rework` and `blocked` packets with Pending Evidence
  still pass; a Pending line only inside a fenced block still passes; the `done`
  message stays word for word.
- AC3: the `in_progress → human_review` gate in `docs/HARNESS.md` names the
  Evidence requirement.
- AC4: the new message has a `tests/run.sh` case (message trace clean), and this
  repository's own packets still pass.

## Design Notes

- Commands: `scripts/harness-check.sh` (reuses the `pk_pending` fact the awk
  scan already computes; no new parsing).
- Domain rules: a line that starts "Pending" means the proof is not written yet;
  `human_review` is the first state where the human reads it.

## Invariants & Flex

- `[INVARIANT]` The Pending detector (which lines count) does not change.
- `[INVARIANT]` The `done` message text and exit codes stay as they are.
- `[FLEX]` Whether the statuses share one branch or one message template.

## Declared Files

```files
scripts/harness-check.sh
tests/run.sh
docs/HARNESS.md
docs/TEST_MATRIX.md
docs/GARDEN_LEDGER.md
docs/ROADMAP.md
docs/stories/US-045-evidence-before-review.md
docs/stories/US-045-evidence-before-review.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | `tests/run.sh` case for AC1–AC2, red before the change; mutations of the new condition caught |
| Integration | `bash scripts/validate.sh quick` green with shellcheck on Git Bash, message trace clean |
| E2E | |
| Platform | Linux CI (`quick.yml`) green on the pushed range |
| Release | |
| Model/Property | Optional unless the story owns a state machine, protocol, or invariant that example tests cannot cover: a property test or a model check (TLA+, Lean) |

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

The US-019 L0 rule widens from `done` to `human_review` and `merging`. A consumer
packet already in review with "Pending" Evidence goes red until the proof is
written.

## Workpad

Execution state lives in `docs/stories/US-045-evidence-before-review.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Red on the base: `TESTS_ONLY=status_gate_pending_in_review bash tests/run.sh` → 1 of 1 failed (harness-check passed the 4 in-review packets).
- Green: the new case plus `status_gate_pending_evidence` and `status_gate_pending_spellings` (the done message is unchanged).
- Mutations on copies, each checked applied: M1–M7 caught (workpad Validation).
- `docs/TEST_MATRIX.md` row US-045 added (implemented).
- `bash scripts/validate.sh quick` with shellcheck 0.12.0 on Git Bash: 117 passed, 9 n/a (`scout_enrich_*` need tree-sitter-language-pack), shellcheck clean, message trace clean.
- This repository: `harness-check.sh` passes 45 packets.
- harness-supervise (fresh agent): claim holds; the only finding was the missing Linux CI line, recorded here at merging as for US-044; the gate wording fix is `c888bc1`.
- Pushed `b45326d..1315c7f` on main (rebased over the US-046 packet; `harness-check.sh` passes 46 packets); Linux CI run 51319670806 green (shellcheck clean, 115 passed, 11 n/a).
