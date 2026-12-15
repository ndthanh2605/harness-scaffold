# US-034 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in
     overview.md, design.md, execplan.md and validation.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-034-worktree-remove-data-loss@fdfa316`

## Plan

- [ ] 1. Reproduce; probe link kinds in scratch folders.
- [ ] 2. One case per finding in `tests/run.sh` (red).
- [ ] 3. `scripts/story-worktree.sh` (green); shellcheck clean.
- [ ] 4. One mutation per new guard.
- [ ] 5. Try to break it: link kinds, path names, check order; time it.
- [ ] 6. Skill, `scripts/README.md`, TEST_MATRIX row, F6 backlog item.
- [ ] 7. Full gate on Git Bash and WSL Debian.

## Acceptance Criteria

- [ ] AC1 (F1) nothing outside the worktree is deleted through a link
- [ ] AC2 (F2) a worktree inside the worktree is refused, by name
- [ ] AC3 (F3) a story folder on another branch is refused
- [ ] AC4 (F4) `start` refuses the main working tree
- [ ] AC5 (F5) no success while the story's folder is left
- [ ] AC6 ignored paths are named before they are deleted
- [ ] AC7 nothing is unlinked before every check has passed
- [ ] AC8 every new guard has a killed mutation

## Validation

- [ ] `TESTS_ONLY="<story_worktree cases>" bash tests/run.sh` — AC1–AC7
- [ ] `bash scripts/validate.sh quick` — full gate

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

- 2026-12-15: Work approved under the user's delegation of 2026-12-15.
  `git fetch`: origin/main is the base, nothing to integrate. Result: clean.
  HEAD: fdfa316. `todo → in_progress`.
- 2026-12-15: Probes in scratch folders (git 2.47.1.windows.1). `git worktree
  remove` emptied the target of every junction, with exit 0. Two kinds are not
  in the packet: a junction to a volume path (`\\?\Volume{...}\...`) is a plain
  folder to Git Bash, so `find -type l` misses it; and a junction in place of a
  tracked folder with the same content is clean to `git status`. `cmd dir /S`
  follows junctions and `git clean -n` does not name them; PowerShell lists
  them without following (about 0.5 s).

## Confusions

<!-- only include when something was genuinely unclear during execution -->
