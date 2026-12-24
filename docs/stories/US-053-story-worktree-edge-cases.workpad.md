# US-053 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-053-story-worktree-edge-cases.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-053-story-worktree-edge-cases@0c86ca3`

## Plan

- [x] Baseline: the existing `story_worktree_*` cases
- [ ] One case per met criterion, seen to fail on the unchanged script
- [ ] Change `scripts/story-worktree.sh` (AC1, AC3, AC4, AC5) and its header
- [ ] Skill text
- [ ] `validate.sh quick`, deviation-scan, Evidence, matrix row

## Acceptance Criteria

- [ ] AC1 ambiguous ID in `remove`
- [ ] AC2 qualified form for a top-level packet (not met, D1)
- [ ] AC3 warning for `origin/HEAD`
- [ ] AC4 branch deleted only at the checked commit
- [ ] AC5 moved and switched worktree
- [ ] AC6 messages printed, cases fail without the change

## Validation

- [ ] `TESTS_ONLY=<story_worktree cases> bash tests/run.sh` — old and new cases
- [ ] `bash scripts/validate.sh quick` — whole gate, shellcheck included
- [ ] `bash .harness/deviation-scan.example` — markers and undeclared files

## Deviations

### D1 — AC2 needs a change to deviation-scan, so it is not built  (status: open)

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
- Resolution: needs the human: either ratify taking AC2 out of this story (into
  a follow-up), or approve the change above.

## Notes

- 2026-12-24: Synced story/US-053-story-worktree-edge-cases with origin/main
  (rebase, one commit: 0c86ca3). Result: clean. HEAD: 0c86ca3
- 2026-12-24: Baseline: the 21 existing `story_worktree_*` cases passed.
