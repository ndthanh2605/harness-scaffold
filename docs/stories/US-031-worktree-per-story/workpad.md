# US-031 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in
     overview.md, design.md, execplan.md and validation.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold@db79558`

## Plan

- [x] 1. Commit the packet (`todo`); human approves the plan.
- [x] 2. Cases in `tests/run.sh` (red).
- [x] 3. `scripts/story-worktree.sh` (green); shellcheck clean.
- [x] 4. Mutations M1–M13.
- [x] 5. Skills (`harness-git-worktree`, pull, push, intake step 7), `docs/HARNESS.md`,
      `CLAUDE.md`, templates, `scripts/README.md`, manifest, ADR-0010, ADR-0009 note.
- [x] 6. AC5 rehearsal in a temp clone.
- [ ] 7. `validate.sh quick`; TEST_MATRIX row; supervise (fresh agent); human_review.

## Acceptance Criteria

- [x] AC1 start creates, idempotent
- [x] AC2 epic branch; parallel scan resolves each packet
- [x] AC3 start errors
- [x] AC4 remove refuses unlanded/dirty, removes landed, skip
- [x] AC5 rehearsal, linear history
- [x] AC6 mutations killed
- [ ] AC7 docs agree; quick gate green; CI green
- [ ] AC8 supervise

## Validation

- [x] `TESTS_ONLY="story_worktree_start …" bash tests/run.sh` (five names) — AC1–AC4
- [ ] `bash scripts/validate.sh quick` — full gate, manifest agreement

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — Epic-qualified ID, and no remove from inside  (status: ratified)
- Planned: the call surface is `start|remove|path <ID>` with a bare ID, and
  `remove` runs "from any worktree" (`design.md`).
- Actual / proposed: `<ID>` may also be `<epic>-<ID>` (`E07-US-007`), and
  `remove` exits 1 with a fix line when run from inside its target worktree.
- Crosses invariant: the script's call surface and exit codes.
- Why: IDs repeat across epics, so a bare ID cannot name either story; on
  Windows a folder that is a shell's working directory cannot be deleted.
- Resolution: ratified by the human in chat on 2026-12-15, before the code
  was written.

### D2 — README.md added to Declared Files  (status: ratified)
- Planned: Declared Files without `README.md`.
- Actual / proposed: update its task loop, skill table and script table.
- Crosses invariant: the declared file list.
- Why: it lists every shipped skill and script; leaving it out makes it wrong.
- Resolution: ratified by the human in chat on 2026-12-15, before the edit.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-14: Packet written at intake. Human chose: branch + ff-only land,
  bash deviation log for US-032, worktree story first.
- 2026-12-15: Human approved the plan in chat ("duyet"). Synced main with
  origin/main. Result: clean. HEAD: db79558. `todo → in_progress`.
- 2026-12-15: The five cases failed first (script missing), then passed.
  Mutations M1–M13: 13/13 killed, script restored (`cmp`). M11–M13 were
  added for D1 and `--no-track`.
- 2026-12-15: AC5 rehearsal in a temp clone with a bare origin. US-901 and
  US-902 ran in two worktrees. US-901 landed; US-902 was rejected
  (`non-fast-forward`), then rebased and landed. `git log --merges` was empty
  and both worktrees and branches were removed. `validate.sh quick` inside a
  worktree: 50 cases, `=== validate:quick passed ===`. The first try of that
  gate failed in shellcheck because the clone took the machine's
  `core.autocrlf=true` and checked out CRLF. This repo sets it to `false`, and
  a linked worktree shares that setting (checked: scripts are LF there).
- 2026-12-15: D2 applied. `validate.sh quick`: 50 cases,
  `=== validate:quick passed ===`, 2m52s on a busy machine. Control on
  `tests/run.sh` alone, interleaved: the old 45 cases 126 s and 137 s, all 50
  cases 138 s and 136 s, so the new cases cost no more than the noise.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
