# US-023 Workpad

**Environment:** `windows:F:/Projects/harness-scaffold@a858b8d`

## Plan

- [x] Add the golden install assertion and see it fail
- [x] Write the template and add the manifest line
- [x] Update `docs/templates/story.md` (Evidence, state-machine comment)
- [x] `validate.sh quick`, commit
- [x] `harness-supervise` in a fresh agent, then `human_review`

## Acceptance Criteria

- [x] AC1 template skeletons
- [x] AC2 location and partial-map rule
- [x] AC3 Evidence links and pointer
- [x] AC4 installed, proven by the golden case
- [x] AC5 no repo-local references
- [x] AC6 state-machine comment
- [x] AC7 high-risk templates and product README

## Validation

- [x] `bash scripts/validate.sh quick` — self-check, shellcheck, script tests

## Deviations

### D1 — review fixes need three more files  (status: ratified)
- Planned: the Declared Files in the approved draft
- Actual / proposed: also `docs/templates/high-risk-story/execplan.md`,
  `docs/templates/high-risk-story/validation.md`, `docs/product/README.md`
- Crosses invariant: Declared Files list
- Why: an independent review found the high-risk templates still describing the
  PR gate with no artifact guidance, and only a weak pointer to the template
- Resolution: ratified by the human in chat, 2026-12-13

## Notes

- 2026-12-13: Synced main with origin/main. Result: clean. HEAD: a858b8d
- 2026-12-13: Human approved the draft, including AC6, in chat.
- 2026-12-13: Reproduction: `docs/templates/feature-map.md` does not exist and
  the install manifest has no entry for it.
- 2026-12-13: Golden install case failed with "docs/templates/feature-map.md
  not installed" before the manifest line was added.
- 2026-12-13: Committed 5d83826 (not pushed).
- 2026-12-13: harness-supervise passed with no defects. Moved to human_review.
- 2026-12-13: Human approved US-023 in chat, including close-out and push.
- 2026-12-13: Gardener sweep fada671..f585ef2 recorded in the ledger.
- 2026-12-13: Pushed, CI green; closed as done.
