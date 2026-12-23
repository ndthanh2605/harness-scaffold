# US-044 Story Ids Unique

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Product Contract

Two story packets never carry the same ID within one scope (the top level of
`docs/stories/`, or one epic folder). `scripts/harness-check.sh` fails when they do
and names both packets, and `scripts/new-story.sh` refuses an ID that a packet
already uses. Backlog item "Two Story Packets Can Carry the Same ID".

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "Two Story Packets Can Carry the Same ID"
- `docs/stories/README.md` (where packets live; IDs repeat only across epics)
- `docs/GARDEN_LEDGER.md` row `duplicate-story-id`

## Acceptance Criteria

- AC1: `harness-check.sh` exits 1 with one `FAIL:` line per extra packet when two
  packets in one scope share an ID, whatever their slugs and lanes (normal packet,
  high-risk bundle); the line names both paths and says how to fix it.
- AC2: the same ID in two different epics, or once at the top level and once in an
  epic, still passes (the scope rule of "Story IDs Are Unique Only Within an Epic").
- AC3: `new-story.sh <ID> <slug>` exits 1 with a message naming the existing packet
  when a packet or bundle with that ID is already in `docs/stories/`, for any slug,
  and writes nothing.
- AC4: every new message has a `tests/run.sh` case (the US-043 message trace stays
  clean), and this repository's own packets still pass.

## Design Notes

- Commands: `scripts/harness-check.sh`, `scripts/new-story.sh`.
- Domain rules: the ID is the `US-NNN` prefix `story_id` already reads; the scope is
  the epic folder named in the path (`epics/E<NN>-...`), or none.

## Invariants & Flex

- `[INVARIANT]` Exit codes and the existing messages of both scripts stay as they are.
- `[INVARIANT]` IDs may repeat across epics.
- `[FLEX]` Where in the scripts the check sits and how the scope key is built.

## Declared Files

```files
scripts/harness-check.sh
scripts/new-story.sh
tests/run.sh
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
docs/ROADMAP.md
docs/stories/US-044-story-ids-unique.md
docs/stories/US-044-story-ids-unique.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | `tests/run.sh` cases for AC1–AC3, each red before the change; mutations of the new rules caught |
| Integration | `bash scripts/validate.sh quick` green with shellcheck on Git Bash, message trace clean |
| E2E | |
| Platform | Linux CI (`quick.yml`) green on the pushed range |
| Release | |
| Model/Property | |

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

A new L0 rule in `harness-check.sh` and a new refusal in `new-story.sh`. A consumer
that already holds two packets with one ID goes red until one is renumbered.

## Workpad

Execution state lives in `docs/stories/US-044-story-ids-unique.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Red on the base: `TESTS_ONLY="harness_check_duplicate_ids new_story_id_in_use" bash tests/run.sh` → 2 of 2 failed (harness-check passed 6 packets, three of them US-900; new-story wrote `US-970-beta`).
- Green: both cases plus `new_story_refusals`, `new_story_paths`, `epic_packet_missing_status`.
- Mutations on copies, each checked applied: M1–M7 caught (workpad Validation); M8 showed a redundant guard, deleted.
- harness-supervise (fresh agent) found that the same slug in the other lane passed `new-story.sh`; fixed (only the path of this run's lane is skipped) with asserts in `new_story_id_in_use`.
- `bash scripts/validate.sh quick` with shellcheck 0.12.0 on Git Bash: 114/114 cases, message trace clean.
- After the rebase onto US-042 (`8a24ca5`): `validate.sh quick` on Git Bash, 116 passed, 7 n/a (the `scout_enrich_*` cases need tree-sitter-language-pack), shellcheck clean.
- Pushed `8a24ca5..d973e7d` on main; Linux CI run 51283945925 green (shellcheck clean, 114 passed, 9 n/a).
