# US-044 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-044-story-ids-unique.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-044-story-ids-unique@f3b236b`

## Plan

- [x] 1. Cases first: `harness_check_duplicate_ids`, `new_story_id_in_use`; both red on the base
- [x] 2. `harness-check.sh`: one packet per ID per scope (top level, or one epic), after the packet loops
- [x] 3. `new-story.sh`: refuse an ID a packet or bundle (folder with `execplan.md`) already uses; the same slug is left to the overwrite refusal
- [x] 4. Mutations of the new rules on copies
- [x] 5. `validate.sh quick` with shellcheck, message trace clean

## Acceptance Criteria

- [x] AC1: three US-900 at the top level → rc 1, one FAIL for `US-900-beta.md` and one for `US-900-gamma/execplan.md`, each naming `US-900-alpha.md`; the first is not flagged
- [x] AC2: US-900 at the top level, in E01 and in E02 → rc 0; a second US-900 in E01 → rc 1 naming the E01 packet; `US-9001` is another ID
- [x] AC3: `new-story.sh US-970 beta` after `US-970 alpha` → rc 1 naming the packet, no file written; a bundle `US-971-alpha` blocks `US-971 beta`; `US-970 gamma --high-risk` makes no bundle; `US-97` is free next to `US-970`; a `US-972-artifacts/` folder blocks nothing
- [x] AC4: the two new messages print in the new cases; this repo's 44 packets pass

## Validation

- [x] Red first: `TESTS_ONLY="harness_check_duplicate_ids new_story_id_in_use" bash tests/run.sh` on the base → both FAIL (harness-check rc 0 with 6 packets, three of them US-900; new-story created `US-970-beta`)
- [x] Green: the same two plus `new_story_refusals new_story_paths epic_packet_missing_status` → 5/5
- [x] Mutations (copies, each checked applied with `cmp`): M1 viol removed, M2 scope always top level, M3 owner never recorded → `harness_check_duplicate_ids`; M4 refusal removed, M6 execplan test removed → `new_story_id_in_use`; M5 same-slug skip removed, M7 workpad skip removed → `new_story_refusals`. M8 (`[ -f ]` on the `*.md` branch removed) survived: the guard was redundant (an unmatched glob does not end in `.md`), so it was deleted
- [x] `bash scripts/validate.sh quick` with shellcheck 0.12.0 on Git Bash: harness-check 44 packets clean, `shellcheck: shell gates clean`, 114/114 cases, message trace clean (rerun after the supervise fix, below)
- [x] Linux CI on the pushed range: run 51283945925 green on `d973e7d` (114 passed, 9 n/a)

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

None.

## Notes

- 2026-12-23: the human asked in chat to finish the three follow-ups of the US-043 supervise and garden sweep and push to main ("làm nốt 3 việc b đề xuất, và push lên main"). That message is the approval to merge this story once validation is green; recorded here as the `human_review → merging` approval.
- 2026-12-23: packet pushed on main (`f3b236b`), worktree from `story-worktree.sh start US-044`; synced with origin/main at start.
- 2026-12-23: the existing `refusing to overwrite` message of `new-story.sh` is kept (invariant): a packet with the same ID and the same slug is left to it.
- 2026-12-23: harness-supervise (fresh agent) on `584c9cf`: everything rerun matched, two findings. (1) AC3 did not hold for the same slug in the other lane (`US-980 alpha`, then `US-980 alpha --high-risk`, rc 0, a bundle beside the packet): the same-slug skip took both lane paths. Fixed: only the path this run would write is skipped; `new_story_id_in_use` now asserts both directions (red on `584c9cf`). (2) `## Evidence` read "Pending." at `human_review` and the matrix had no row: both filled. Ledger: `duplicate-story-id` and `status-gate-prose` rows updated. Its process note (approval given before the report) is answered by the fix: the approval was for this story done right, and no finding is left open.
