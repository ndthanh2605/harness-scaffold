# US-053 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-053-story-worktree-edge-cases.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-053-story-worktree-edge-cases@0c86ca3`

## Plan

- [x] Baseline: the existing `story_worktree_*` cases
- [x] One case per met criterion, seen to fail on the unchanged script
- [x] Change `scripts/story-worktree.sh` (AC1, AC3, AC4, AC5) and its header
- [x] Skill text
- [x] `validate.sh quick`, deviation-scan, Evidence, matrix row
- [x] After D1: rebase onto `origin/main`, check again, `human_review`

## Acceptance Criteria

AC2 (qualified form for a top-level packet) is not part of this story: D1 moved
it to a follow-up.

- [x] AC1 ambiguous ID in `remove`
- [x] AC3 warning for `origin/HEAD`
- [x] AC4 branch deleted only at the checked commit
- [x] AC5 moved and switched worktree
- [x] AC6 messages printed, cases fail without the change

## Validation

- [x] `TESTS_ONLY=<story_worktree cases> bash tests/run.sh` — old and new cases
- [x] `bash scripts/validate.sh quick` — whole gate, shellcheck included
- [x] `bash .harness/deviation-scan.example` — markers and undeclared files

## Deviations

### D1 — AC2 needs a change to deviation-scan, so it is not built  (status: ratified)

- Planned: give a top-level packet that shares its ID with an epic packet a
  qualified form, so that `start` can take it, consistent with how
  `.harness/deviation-scan` resolves a story branch.
- Actual / proposed: nothing built for AC2. No branch name makes the unchanged
  scan resolve that packet: a branch without an epic matches every packet with
  the ID and exits 1 ("several packets carry id"), a branch with an epic matches
  only packets in that epic folder, and any other prefix gives "no story id —
  skip", which would switch the gate off. Proposed follow-up, both halves in one
  change:
  1. `.harness/deviation-scan.example`: on a story branch without an epic, when
     several packets carry the ID and exactly one is outside
     `docs/stories/epics/`, take that one (epic stories' branches always carry
     the epic).
  2. `scripts/story-worktree.sh`: accept `top-<ID>` for the top-level packet in
     all three commands, keep the branch `story/<ID>-<slug>`, and name `top-<ID>`
     in the "several packets" message. Then `remove <ID>` can refuse every
     ambiguous bare ID, also for a branch without an epic.
  Consumers who copied the scan need the new copy.
- Crosses invariant: `.harness/deviation-scan.example` is not changed; the file
  list.
- Why: the change loosens a refusal of a shipped gate and edits a file outside
  this story's scope.
- Resolution: ratified by the human on 2026-12-24: "split (b) out to a
  follow-up", with the two high-risk entries. `.harness/deviation-scan` stays
  unchanged. The answer was given in the orchestrator session's chat and
  reached this branch through the orchestrator.

## Notes

- 2026-12-24: Synced story/US-053-story-worktree-edge-cases with origin/main
  (rebase, one commit: 0c86ca3). Result: clean. HEAD: 0c86ca3
- 2026-12-24: Baseline: the 21 existing `story_worktree_*` cases passed.
- 2026-12-24: Reproduced before the fix: the four new cases failed on the
  unchanged script, each with the backlog's symptom (`remove US-103` removed
  `E07-US-103-one`; a stale `origin/HEAD` started without a word; a commit made
  during `remove` was deleted with its branch; a moved and switched worktree
  gave `removed: no worktree`).
- 2026-12-24: AC1 asks the packets only for a branch that carries an epic.
  Refusing every ambiguous bare ID would leave a top-level story with no name
  that removes it, until D1 gives it one. So `remove US-007` still removes the
  top-level story's branch when an epic packet shares the ID.
- 2026-12-24: One existing case changed: `story_worktree_rare_messages` now
  fails `git update-ref -d`, not `git branch -D`; its expected message is the
  same.
- 2026-12-24: Submodules (optional): no change. The message already names them
  and says to ask the human; every other way out deletes a submodule's git
  folder, which can hold unpushed commits.
- 2026-12-24: `validate.sh quick` passed (137 cases, 09:14 to 09:54) and the
  suite passed on Linux in WSL. Status `blocked`, not `human_review`: that gate
  needs every deviation ratified, and D1 is open. Once it is ratified, the
  status can move to `human_review` with no further work on the code.
- 2026-12-24: D1 ratified. Status `blocked` -> `in_progress` (the state machine
  lists no other way out of `blocked`); `human_review` follows once the branch
  is rebased and checked again.
- 2026-12-24: Stopped here: Windows could not start `git.exe` any more
  (`0xC000009A`, a kernel handle leak) and needs a reboot. The D1 edits of the
  packet, this workpad and `docs/TEST_MATRIX.md` are NOT committed. No
  background run is left. Remaining steps:
  1. `git status` (three modified files), then commit them.
  2. `git fetch origin && git rebase origin/main`. Expected conflict:
     `docs/TEST_MATRIX.md` only; keep both rows, US-048 first. Last seen,
     `origin/main` was 6 commits ahead (US-048). If US-052 has landed, the
     script and `tests/run.sh` can conflict too.
  3. Write the sync line here, and the new commit ids into the packet's
     Evidence (`4632466`, `0c86ca3`).
  4. `TESTS_JOBS=4 TESTS_ONLY="$(sed -n 's/^  \(story_worktree[a-z_]*\)$/\1/p' tests/run.sh | tr '\n' ' ')" bash tests/run.sh`,
     `bash scripts/harness-check.sh`, and shellcheck on
     `scripts/story-worktree.sh` and `tests/run.sh`. Not the full
     `validate.sh quick`: the orchestrator runs it at landing.
  5. Add the results to Evidence, set `human_review`, note the transition here,
     commit; clean tree, no push.
- 2026-12-24: Step 1 was already done (`0e15dfc`). Synced
  story/US-053-story-worktree-edge-cases with origin/main (rebase onto
  `26e5384`, which has US-049 and US-052). Conflicts:
  - `scripts/story-worktree.sh` `find_packet`: kept US-052's messages, which
    name `${EPIC:+$EPIC-}$ID` instead of `$WANT` (`status_on_main` runs it in a
    subshell and no longer sets `WANT`), with US-053's `remove` guard (`$1` =
    remove skips the no-packet refusal; `-le 1`). In `remove`, `EPIC` is still
    the parsed one, so the text is the same as `$WANT`. Comment merged.
  - Skill step 1: both paragraphs kept, the Blocked By refusal first, then the
    `origin/HEAD` warning.
  - `docs/TEST_MATRIX.md`: rows US-048 to US-052 from main, then US-053 (D1
    wording).
  - `tests/run.sh` merged without a conflict: 28 `story_worktree_*` cases, no
    duplicate. `bash -n` clean on the script and the runner.
  New ids: code `1c8c122`; HEAD before this note `1445d04`.
- 2026-12-24: Checks after the rebase: 28 `story_worktree_*` cases passed
  (`TESTS_JOBS=4`, 6 min), `harness-check.sh` clean (55 packets), shellcheck
  0.12.0 and 0.9.0 clean on every shell file. Status `in_progress` ->
  `human_review`: no open deviation (D1 ratified), Evidence holds the proof.
- 2026-12-24 (orchestrator): rebased onto `fd9f1e9` (docs-only US-052 close-out,
  no conflict). `validate.sh quick` passed on `a7e41fb` (143/143). An independent
  supervise found no defect and ran the cold start of the skill text (passed);
  Evidence updated with both and with the current commit ids. Approved
  `human_review → merging` under the human's 2026-12-24 go-ahead to settle
  decisions.
- 2026-12-24: Landed and closed. `validate.sh quick` passed (143/143, Git Bash,
  11 min 13 s) on the head before the last docs-only rebase, `harness-check.sh`
  after it. Pushed `e068032..d3b1a6a`; Linux CI run 51594986064 green.
  `merging → done`.
