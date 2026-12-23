# US-047 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-047-ci-scout-cases.md. -->

**Environment:** `local:harness-scaffold.worktrees/US-047-ci-scout-cases@5603409`

## Plan

- [x] Workflow step for the pack and its grammars
- [x] Fail on a skipped scout case
- [x] Run the blocks in WSL, good and bad
- [x] `harness-supervise`
- [ ] Push, watch CI, close the backlog item

## Acceptance Criteria

- [x] 1. Pinned pack and grammars, fails when unusable
- [x] 2. A skipped scout case fails CI
- [x] 3. A failing case fails the job
- [x] 4. The rung is unchanged

## Validation

- [x] the `run` blocks of the workflow, executed in WSL Debian: see the packet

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

- 2026-12-23: Started from origin/main `5603409` (new worktree, nothing to sync).
- 2026-12-23: `harness-supervise` found no blocking defect. Taken over: `tree-sitter` is
  pinned too. Its findings on `docs/ADOPTION.md` are fixed in a separate tiny commit.
- 2026-12-23: The human asked to finish this and close the session, after being told
  that it adds a download to every CI run. WSL Debian has no `ensurepip`, so the local
  run used `virtualenv` for the `-m venv` call; `ubuntu-latest` has it.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
