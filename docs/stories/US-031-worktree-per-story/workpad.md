# US-031 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in
     overview.md, design.md, execplan.md and validation.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold@db79558`

## Plan

- [x] 1. Commit the packet (`todo`); human approves the plan.
- [x] 2. Cases in `tests/run.sh` (red).
- [x] 3. `scripts/story-worktree.sh` (green); shellcheck clean.
- [x] 4. Mutations M1–M27.
- [x] 5. Skills (`harness-git-worktree`, pull, push, intake step 7), `docs/HARNESS.md`,
      `CLAUDE.md`, templates, `scripts/README.md`, manifest, ADR-0010, ADR-0009 note.
- [x] 6. AC5 rehearsal in a temp clone.
- [x] 7. `validate.sh quick`; TEST_MATRIX row; supervise (fresh agent); human_review.

## Acceptance Criteria

- [x] AC1 start creates, idempotent
- [x] AC2 epic branch; parallel scan resolves each packet
- [x] AC3 start errors
- [x] AC4 remove refuses unlanded/dirty, removes landed, skip
- [x] AC5 rehearsal, linear history
- [x] AC6 mutations killed
- [x] AC7 docs agree; quick gate green; CI green
- [x] AC8 supervise

## Validation

- [x] `TESTS_ONLY="story_worktree_start …" bash tests/run.sh` (nine names) — AC1–AC4
- [x] `bash scripts/validate.sh quick` — full gate, manifest agreement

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

### D3 — Stricter refusals after supervise  (status: ratified)
- Planned: the refusals listed in `design.md` at approval.
- Actual / proposed: also refuse on hidden changes, no remote main branch
  while `origin` exists, a missing or moved folder (and never prune), a HEAD
  off the story branch, and a renamed packet.
- Crosses invariant: the script's call surface.
- Why: supervise showed `remove` losing uncommitted files, counting an
  unpushed commit as landed, and dropping other worktrees' metadata.
- Resolution: ratified by the human in chat on 2026-12-15, before the edit.

### D4 — docs/ADOPTION.md added to Declared Files  (status: ratified)
- Planned: Declared Files without `docs/ADOPTION.md`.
- Actual / proposed: update the list in "Step 6: Execute the story" only.
- Crosses invariant: the declared file list.
- Why: the step described the flow without a worktree and with a PR.
- Resolution: ratified by the human in chat on 2026-12-15, before the edit.

### D5 — `new_story_paths` expects one workpad reference, not two  (status: ratified)
- Planned: existing cases stay unchanged.
- Actual / proposed: the case counted the reference in the state-machine
  comment and the one in `## Workpad`. The comment is now a pointer to
  `docs/HARNESS.md` (ledger `stale-state-machine-copy`, third recurrence), so
  one is left. Every reference must still resolve to a created file.
- Crosses invariant: an existing case's expectation.
- Why: the third copy of the state machine had drifted again.
- Resolution: approved under the human's blanket authority for this session
  (chat, 2026-12-15), not reviewed one by one.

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
- 2026-12-15: `harness-supervise` (fresh subagent) on `6c3df50..f55c7f4`:
  0 undeclared files, gate green, 6 mutations rerun and killed, flow
  reproduced in an installed consumer repo. It found 8 defects. Fixed: hidden
  dirty state, local main as landed, global prune (each with a case that
  failed first), step order in the docs, rebase and detached handling, the
  command in `validation.md`, packet lookup in subfolders and non-ASCII
  folders, renamed packets, four missing cases. Not changed: `start` accepts
  a `done` story, and `remove US-007` acts on the one branch with that ID;
  neither loses work.
- 2026-12-15: Mutations M1–M27 on the final script: 27/27 killed, script
  restored (`cmp`). M19–M21 rerun after the fixture of
  `story_worktree_landed_is_remote` was tightened: killed.
- 2026-12-15: No second full supervise run on the fixes; the human asked to
  finish quickly. Each fix is covered by its case and mutation.
- 2026-12-15: Human gave this session full authority in chat ("b hay toan
  quyen xu ly session nay - t always approve cac de xuat cua b").
  `in_progress → human_review → merging`.
- 2026-12-15: Pushed `6c3df50..74c9c75`. CI run 49570071505 green.
  `merging → done`. The human asked to close now and fix any remaining issue
  in a later session.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
