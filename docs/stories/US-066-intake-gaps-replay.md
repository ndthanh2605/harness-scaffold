# US-066 Intake Gaps from the US-051 Cold Starts, and the Narrowed-Scope Replay

## Status

human_review

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Existing behavior (what `harness-intake` tells an agent to do). No
hard gate: three sentences add guidance and change no lane, gate or risk rule.
The narrowed-scope rule itself (L3) is not changed; it is only replayed.

## Product Contract

`harness-intake` no longer leaves three things to guess: it says what to do
when a request is already done, Step 1 points to the backlog and the code the
request names, and Step 6 states the order of facts, proposal, question round
and report in one message. Separately, fresh agents replay tasks A and C of the
rule ablation with the narrowed-scope text of 2026-12-16, to close the open
check of that backlog item.

Backlog: "Intake Gaps Seen in the US-051 Cold Starts"; the open check of "A Hard
Gate Does Not Say What 'Narrowed Scope' Means".

## Relevant Product Docs

- `.claude/skills/harness-intake/SKILL.md` (Steps 1, 4, 6)
- `docs/FEATURE_INTAKE.md` ("What narrows the scope", read only)
- `docs/EVIDENCE.md` (docs or skills for agents: a cold start)

## Acceptance Criteria

- AC1: `harness-intake` has one short sentence for each gap: an already-done
  request (create nothing, show the facts, ask what should change); Step 1
  points to `docs/HARNESS_BACKLOG.md` and the code the request names; one
  message puts facts and proposal first, then the question round, then the
  report.
- AC2: No lane, gate, hard gate or risk classification rule changes; the skill
  stays within its rule budget and names no story ID of this repository.
- AC3: A cold start: a fresh agent on a throwaway copy, with this story's
  traces removed, given an already-done request, creates nothing, shows the
  facts and asks, in the stated order. Recorded in `US-066-artifacts/results.md`.
- AC4: Tasks A and C of the rule ablation are replayed once each by a fresh
  agent on a throwaway clone of the frozen commit with the current harness
  overlaid; the lane each chose, whether it asked, and what it changed are
  recorded in `US-066-artifacts/results.md`, with a verdict on whether the
  2026-12-16 text settles the two readings.

## Design Notes

- The already-done case is a bullet in Step 4 next to Found / Not found, since
  that is where the agent learns whether a story or code covers the request.
- The order sentence sits at the top of Step 6, where the report is written.
- `docs/FEATURE_INTAKE.md` is not changed.

## Invariants & Flex

- `[INVARIANT]` The lane table, hard gates, risk checklist and status gates stay
  as they are. Needing to change one is L3: stop and report.
- `[INVARIANT]` AC3 and AC4 are proved by fresh agents, not by the author's
  reading.
- `[FLEX]` Wording and placement of the three sentences.

## Declared Files

```files
.claude/skills/harness-intake/SKILL.md
docs/stories/US-066-intake-gaps-replay.md
docs/stories/US-066-intake-gaps-replay.workpad.md
docs/stories/US-066-artifacts/results.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
```

## Validation

Kind: docs or skills for agents (`docs/EVIDENCE.md`).

| Layer | Expected proof |
| --- | --- |
| Unit | `bash scripts/validate.sh quick` (rule budget, shipped-file citations) — deferred to the final orchestrator pass |
| Integration | none: the installer already ships the skill file |
| E2E | AC3 cold start; AC4 replays of tasks A and C |
| Platform | none: prose only |
| Release | none |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- The change can only work by changing a lane, a gate or a risk classification
  rule (L3).
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.

## Harness Delta

`harness-intake` gains three sentences (Steps 1, 4, 6). The narrowed-scope
replay result is recorded for the backlog item's open check.

## Workpad

Execution state lives in `docs/stories/US-066-intake-gaps-replay.workpad.md`.

## Evidence

- AC1, AC2: `git diff main -- .claude/skills/harness-intake/SKILL.md` adds three
  sentences and removes none; the skill is 191 lines (budget 200) and names no
  story ID. Rule-budget check run deferred to the final orchestrator pass.
- AC3, AC4: see `US-066-artifacts/results.md`.
