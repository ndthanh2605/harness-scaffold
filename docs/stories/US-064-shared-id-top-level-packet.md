# US-064 A Top-Level Packet That Shares an Epic Packet's ID

## Status

human_review

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

A story whose packet sits outside `docs/stories/epics/` can be started, found and
removed with `scripts/story-worktree.sh` even when an epic packet carries the same
ID, and `.harness/deviation-scan` resolves that story's branch to its packet. A bare
ID that several packets carry is refused by every command that reads the packets,
so `remove` can never delete the wrong story's branch.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "A Top-Level Packet That Shares Its ID With an Epic
  Packet Cannot Be Started" (Evidence, Suggested Improvement)
- `docs/ROADMAP.md` → Phase 11
- `docs/stories/US-031-worktree-per-story/`, `docs/stories/US-034-worktree-remove-data-loss/`,
  `docs/stories/US-053-story-worktree-edge-cases.md` (workpad D1 moved this here)
- `.claude/skills/harness-git-worktree/SKILL.md`

## Acceptance Criteria

- AC1: `.harness/deviation-scan.example`, on a story branch without an epic, takes
  the single packet outside `docs/stories/epics/` when several packets carry the
  ID; with two or more such packets it still exits 1 ("several packets carry id").
- AC2: `scripts/story-worktree.sh` accepts `top-<ID>` in `start`, `path` and
  `remove`, and in a `## Blocked By` line; it selects only the packet and branches
  outside an epic, and the branch stays `story/<ID>-<slug>`.
- AC3: The "several packets" message of a bare ID names each qualified form
  (`top-US-007, E07-US-007`); the "several branches" message names `top-<ID>`. A
  qualified ID that still matches several packets is refused with "rename or delete
  all but one".
- AC4: `remove <ID>` refuses every bare ID that several packets carry on the main
  branch, also when the branch it found has no epic; the worktree and branch stay.
  `remove top-<ID>` removes the top-level story.
- AC5: Every changed or new message is printed by a case (US-043 message trace);
  the harness-git-worktree skill names `top-<ID>`; `docs/TEST_MATRIX.md` has a row.

## Design Notes

- `parse_id` splits the argument into `ID`, `EPIC` and `TOP` (and `QUAL`, the
  prefix as typed); `status_on_main` reuses it, so a blocker written `top-US-007`
  resolves the same way.
- `names_story` rejects an epic-prefixed branch or folder name when `TOP` is set;
  `find_packet` skips epic packets.
- `start` with a bare ID keeps today's branch lookup (it may still see an epic
  branch and ask for a rename), so a packet moved out of an epic is still caught.
- `remove` now always runs `find_packet remove` (one `git ls-tree` more for a
  top-level story); zero packets still pass, for a packet deleted after landing.

## Invariants & Flex

- `[INVARIANT]` Branch names do not change: `story/<ID>-<slug>` and
  `story/<epic>-<ID>-<slug>`.
- `[INVARIANT]` Every refusal `remove` had before stays.
- `[FLEX]` Message wording, variable names, case names.

## Declared Files

```files
docs/stories/US-064-shared-id-top-level-packet.md
docs/stories/US-064-shared-id-top-level-packet.workpad.md
scripts/story-worktree.sh
.harness/deviation-scan.example
.claude/skills/harness-git-worktree/SKILL.md
tests/run.sh
docs/TEST_MATRIX.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | — |
| Integration | `tests/run.sh` cases `story_worktree_top_level_shared_id`, `deviation_scan_top_level_shared_id`, `story_worktree_remove_ambiguous_id`, and the changed expectations in `story_worktree_start_errors`, `story_worktree_blocked_by_ids`, `story_worktree_rare_messages`; since every `remove` now reads the packets, all `story_worktree_*` and `deviation_scan_*` cases (deferred to the final pass) |
| E2E | — |
| Platform | Windows (Git Bash); CI on Linux runs the quick rung |
| Release | `bash scripts/validate.sh quick` with the message trace (deferred to the orchestrator's final pass) |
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

Consumers who copied `.harness/deviation-scan.example` to `.harness/deviation-scan`
need the new copy for AC1.

## Workpad

Execution state lives in `docs/stories/US-064-shared-id-top-level-packet.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

2026-12-25, Windows (Git Bash). No test, shellcheck or gate was run in this
session (another session is timing runs on the machine); all verification is
deferred to the orchestrator's final pass — see the workpad.
