# US-052 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-052-story-blocked-by.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-052-story-blocked-by@c2eaded`

## Plan

- [x] 1. Cases first: `story_worktree_start_blocked`, `story_worktree_blocked_by_ids`, `story_worktree_blocked_by_format`; red on the base
- [x] 2. `story-worktree.sh`: read the section from the packet on main, resolve each ID with `find_packet`, refuse in `start`
- [x] 3. Template sections, skill text, `scripts/README.md`
- [ ] 4. Mutations of the new rules on copies
- [ ] 5. `validate.sh quick` with shellcheck, message trace clean

## Acceptance Criteria

- [ ] AC1: refuse while a blocker is not done on the remote main
- [ ] AC2: ID resolution, unknown and ambiguous IDs, high-risk bundles
- [ ] AC3: unreadable lines refused; what blocks nothing
- [ ] AC4: templates, skill, message coverage

## Validation

- [x] Red first: `TESTS_ONLY="story_worktree_start_blocked story_worktree_blocked_by_ids story_worktree_blocked_by_format" bash tests/run.sh` on the unchanged script → 3 of 3 failed (`start US-105` exit 0 where 1 is expected)
- [ ] Green: the same three
- [ ] Mutations on copies
- [ ] `TESTS_JOBS=4 bash scripts/validate.sh quick` with shellcheck

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

None.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-24: The packet was a draft skeleton. The first implementation pass was
  made before the packet and this plan were filled in (workpad-first not kept).
- 2026-12-24: Parallel sessions: US-053 also edits `story-worktree.sh`
  (`remove`, a warning in `start`), US-049 and US-054 edit `tests/run.sh`. Edits
  here are two functions, one call in `cmd_start`, `PACKET` in `find_packet`,
  and a contiguous block of cases.
