# US-023 Workpad

**Environment:** `windows:F:/Projects/harness-scaffold@a858b8d`

## Plan

- [ ] Add the golden install assertion and see it fail
- [ ] Write the template and add the manifest line
- [ ] Update `docs/templates/story.md` (Evidence, state-machine comment)
- [ ] `validate.sh quick`, commit
- [ ] `harness-supervise` in a fresh agent, then `human_review`

## Acceptance Criteria

- [ ] AC1 template skeletons
- [ ] AC2 location and partial-map rule
- [ ] AC3 Evidence links and pointer
- [ ] AC4 installed, proven by the golden case
- [ ] AC5 no repo-local references
- [ ] AC6 state-machine comment

## Validation

- [ ] `bash scripts/validate.sh quick` — self-check, shellcheck, script tests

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
