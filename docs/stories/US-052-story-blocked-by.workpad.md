# US-052 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-052-story-blocked-by.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-052-story-blocked-by@c2eaded`

## Plan

- [x] 1. Cases first: `story_worktree_start_blocked`, `story_worktree_blocked_by_ids`, `story_worktree_blocked_by_format`; red on the base
- [x] 2. `story-worktree.sh`: read the section from the packet on main, resolve each ID with `find_packet`, refuse in `start`
- [x] 3. Template sections, skill text, `scripts/README.md`
- [x] 4. Mutations of the new rules on copies
- [x] 5. `validate.sh quick` with shellcheck, message trace clean
- [x] 6. Rework from the supervise pass: committed, rebased, cases and mutations run (Notes)
- [x] 7. Second rework from the re-supervise (D2): committed, rebased, cases, mutations and blind cold start run (Notes)
- [x] 8. Third rework from the third supervise (D3): look-alike heading, open comment, `;` separator; cases and mutations run (Notes)

## Acceptance Criteria

- [x] AC1: refuse while a blocker is not done on the remote main
- [x] AC2: ID resolution, unknown and ambiguous IDs, high-risk bundles
- [x] AC3: unreadable lines refused; what blocks nothing; heading in any case and blanks; open fence or comment, or a look-alike heading, refused (D1, D2, D3)
- [x] AC4: templates, skill, message coverage

## Validation

- [x] Red first: `TESTS_ONLY="story_worktree_start_blocked story_worktree_blocked_by_ids story_worktree_blocked_by_format" bash tests/run.sh` on the unchanged script → 3 of 3 failed (`start US-105` exit 0 where 1 is expected)
- [x] Green: the same three, and all 24 `story_worktree_*` cases with 3 related ones → 27 of 27
- [x] Mutations on a throwaway clone: 10 of 10 caught (packet Evidence)
- [x] `TESTS_JOBS=4 bash scripts/validate.sh quick` with shellcheck 0.12.0 at `d6181a7` → 136 of 136, `=== validate:quick passed ===`, 2448 s
- [x] `bash .harness/deviation-scan.example` → clean; the three new cases on Linux (WSL, mawk) → pass

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — AC3 narrows the heading and covers fences in the section  (status: ratified)
- Planned: AC3 as first written; the script read any heading that starts
  `## Blocked By`, and counted IDs inside a fenced block of the section.
- Actual / proposed: only a heading line that is exactly `## Blocked By` (any
  case, trailing blanks allowed) opens the section; fenced blocks block nothing,
  inside the section too, as AC3 already said of examples.
- Crosses invariant: AC3 (unmarked parts of the packet count as invariants).
- Why: supervise findings. `## Blocked by upstream vendor` in a consumer packet
  was parsed, and the code did not match its comment or AC3 on fences.
- Resolution: ratified by orchestrator, to be confirmed by the human at review
  (2026-12-24).

### D2 — AC3 refuses a hidden section and reads blanks in the heading  (status: ratified)
- Planned: AC3 as rewritten by D1; the heading had exactly one space between
  the words, and an open fence was refused only when the section opened it.
- Actual / proposed: the heading allows blanks or tabs between and after the
  words (`##  Blocked By`); a packet that has the heading anywhere and leaves a
  fenced block open is refused (an open fence before the section hid it, and
  `start` went on); with no heading, an open fence blocks nothing. Fence
  matching stays simpler than CommonMark, recorded in Design Notes.
- Crosses invariant: AC3 (unmarked parts of the packet count as invariants).
- Why: fresh re-supervise findings: three parser gaps (hidden section, heading
  whitespace silently ignored, a surviving mutant `inside = listed` → `inside = 1`
  with no case).
- Resolution: ratified by orchestrator under the human's 2026-12-24 go-ahead to
  settle decisions (2026-12-24).

### D3 — AC3 fails closed on a heading or comment it cannot read  (status: ratified)
- Planned: AC3 as rewritten by D2; shapes of the heading that the strict parser
  did not read (indented, bold, `## Blocked By:`, `## Blocked By ##`, after an
  open comment, followed by a comment) let `start` go on silently.
- Actual / proposed: a loose scan of the raw packet for a line that looks like
  the heading; if one exists and no section was read, `start` refuses and
  quotes it. An HTML comment left open in a packet with the heading is refused
  like an open fence. `;` separates IDs. The CommonMark fence gaps and setext
  headings are recorded in Design Notes as known gaps for a backlog follow-up.
- Crosses invariant: AC3 (unmarked parts of the packet count as invariants).
- Why: a third supervise found more shapes where a packet with a Blocked By
  section started silently; a general fail-closed rule replaces patching shapes
  one by one.
- Resolution: ratified by orchestrator under the human's 2026-12-24 go-ahead to
  settle decisions (2026-12-24).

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
- 2026-12-24: Synced `story/US-052-story-blocked-by` with `origin/main`
  (`0c86ca3`). Result: clean. HEAD: `785c334`.
- 2026-12-24: US-048 reached `origin/main` during the full run. It appends a
  `TEST_MATRIX.md` row where this story does; the landing rebase keeps both.
- 2026-12-24: `harness-check.sh` existence check for listed IDs not added
  (packet Design Notes).
- 2026-12-24: Rework from the supervise pass, decided by the orchestrator:
  (1) exact heading, with a `## Blocked by upstream vendor` case (D1);
  (2) fenced blocks in the section are skipped (`!listed &&` removed), comment
  fixed, case added (D1); (3) the refusal says to ask the human before removing
  a blocker, case added. No AC text changes for (3).
- 2026-12-24: Added with (2), not part of those decisions: a fence the section
  opens and never closes is refused. Skipping its content alone would have
  hidden the blockers after it, against the fails-closed invariant.
- 2026-12-24: **State at stop.** Windows could no longer start `git.exe`
  (`0xC000009A`, kernel handle leak; needs a reboot). Uncommitted:
  `scripts/story-worktree.sh`, `tests/run.sh`, the packet, this workpad. HEAD is
  `71ec563`; no rebase was started. Only `bash -n` was run on the two scripts
  (both pass).
- Remaining steps after the reboot:
  1. `git fetch`, then rebase onto `origin/main` (commit or stash first). The
     only expected conflict is `docs/TEST_MATRIX.md`: keep both rows, US-048
     first. It can come up twice (`d6181a7` adds the row, `71ec563` edits it).
  2. `TESTS_ONLY` with every `story_worktree_*` case; `bash
     scripts/harness-check.sh`; shellcheck on `scripts/story-worktree.sh` and
     `tests/run.sh`. No full `validate.sh quick`: the orchestrator runs it at
     landing.
  3. Show the new assertions fail (a throwaway clone): put `!listed &&` back
     on the fence rule; widen the heading test to `/^## blocked by/`; delete the
     `END` rule; drop the "Ask the human" sentence.
  4. Put the results in the packet `## Evidence` (drop "have not been run yet"),
     tick Plan 6 and AC3, commit, leave the tree clean, do not push.
- 2026-12-24 (after the reboot): steps 1–4 above done. The rework is committed
  as `098db32`, rebased onto `origin/main` at `a120e3d`; `docs/TEST_MATRIX.md`
  conflicted twice, resolved with both rows, US-048 first. 24 of 24
  `story_worktree_*` cases before and after the rebase; shellcheck and
  `harness-check.sh` clean. Mutations were applied in the worktree to a saved
  copy of the script and restored with `cmp` after each (not a throwaway
  clone): 4 of 4 caught. The US-052 `TEST_MATRIX.md` row is renewed for the
  exact heading and the open fence. Status back to `human_review`; not pushed.
- 2026-12-24: Second rework from the re-supervise (D2, decided by the
  orchestrator): an open fence in a packet with the heading anywhere is refused;
  blanks or tabs in the heading are read; a case for an open fence with no
  heading; CommonMark fence gap recorded in Design Notes. Committed as
  `d27725c`, rebased onto local `main` at `021f212` (three `TEST_MATRIX.md`
  conflicts, rows kept in id order, US-049..US-052). 24 of 24
  `story_worktree_*` cases before and after; 6 of 6 mutants caught; shellcheck
  and `harness-check.sh` clean; blind cold start of the skill text passed
  (packet Evidence). The mutants ran from a private scratchpad folder: another
  agent had overwritten the shared `mut.sh`, so one batch of runs was discarded.
  Status stays `human_review`; not pushed.
- 2026-12-24: Third rework from the third supervise (D3, decided by the
  orchestrator), on top of the orchestrator's `7c3c39d` (open-fence hint, kept):
  a loose look-alike heading scan that refuses when no section was read; an
  open HTML comment in a packet with the heading is refused; `;` separates IDs;
  Design Notes state the CommonMark fence and setext gaps for a backlog
  follow-up. `inside` in the fence `END` test is left as is. The open-comment
  test is `comment && heading`: `inside` is set only by fences, and a comment
  opened in the section implies the heading. 24 of 24 `story_worktree_*` cases,
  9 of 9 mutants, shellcheck and `harness-check.sh` clean (packet Evidence).
  The US-052 `TEST_MATRIX.md` row is renewed. Status stays `human_review`; not
  pushed.
- 2026-12-24 (orchestrator): reviewed the D3 diff myself instead of a fourth
  supervise pass; the third pass's findings are what D3 answers, and the shapes it
  leaves (4-space-indented or info-string fences, setext headings) go to a backlog
  follow-up. Kept `comment && heading` for the open-comment test (the implementer's
  reasoning holds: `inside` is set only by fences). Checked the shipped templates:
  their `## Blocked By` section holds only a comment and reads as empty. `validate.sh
  quick` passed on `5931a6d` (139/139 cases, Git Bash); the 24 `story_worktree_*`
  cases on WSL Debian with mawk 1.3.4: 22 passed, 2 not applicable there. Approved
  `human_review → merging` under the human's 2026-12-24 go-ahead to settle decisions.
- 2026-12-24: Landed and closed. Pushed `021f212..695b6e2`; Linux CI run
  51586879375 failed on SC2030/SC2031, fixed in `26e5384` (pushed
  `695b6e2..26e5384`); CI run 51587769705 green. `merging → done`.
