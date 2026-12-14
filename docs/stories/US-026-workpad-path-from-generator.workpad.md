# US-026 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-026-workpad-path-from-generator.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold@60eb685`

## Plan

- [x] 1 Red: add `tests/run.sh` case `new_story_paths` (normal + `--high-risk`),
  register it in `ALL_CASES`, run it on the unfixed tree and see it fail.
- [x] 2 Green: `scripts/new-story.sh` substitutes `US-XXX.workpad.md`,
  `US-XXX/workpad.md` and `US-XXX.md` with the real `<ID>-<slug>` paths
  before the generic `US-XXX` substitution; fix the wording in
  `docs/templates/story.md`, `story.workpad.md`,
  `high-risk-story/execplan.md` and `high-risk-story/workpad.md`.
- [x] 3 Mutation: drop the path substitution from `new-story.sh` and see the
  case fail again; restore.
- [x] 4 Align prose: `harness-git-pull` Inputs, `harness-supervise` Inputs,
  `README.md` workpad sentence, `docs/HARNESS.md` `todo → in_progress` gate.
- [x] 5 AC4 grep over shipped files; full `tests/run.sh` (41 cases);
  `validate.sh quick` with shellcheck on `PATH`.

## Acceptance Criteria

- [x] AC1 normal packet and workpad name only story files that exist
- [x] AC2 high-risk bundle names only story files that exist
- [x] AC3 case registered, red before the fix, red under the mutation
- [x] AC4 no shipped file keeps the wrong names or "agent creates" wording

## Validation

- [x] `TESTS_ONLY=new_story_paths bash tests/run.sh` — AC1–AC3
- [x] `bash tests/run.sh` — 41 cases, all ok
- [x] `bash scripts/validate.sh quick` (shellcheck on `PATH`) — ends `=== validate:quick passed ===`

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — AC4 excludes the template placeholders  (status: ratified)
- Planned: AC4 (committed in `60eb685`) said no shipped file keeps
  `US-XXX.workpad.md`, `US-XXX/workpad.md` or `US-XXX.md`.
- Actual / proposed: AC4 excludes `docs/templates/`, where those forms stay
  as the placeholders `new-story.sh` substitutes. AC1/AC2 prove they resolve.
- Crosses invariant: an acceptance criterion's wording (scope, not proof
  method).
- Why: the Structure fix keeps the placeholder in the template and makes the
  generator turn it into the real path; the committed AC4 wording would
  forbid the very input the fix relies on.
- Resolution: ratified by the human in chat on 2026-12-14, together with the
  story approval.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-14: Human approved the backlog item and this story, and decided the
  9 old packets stay as history. Packet committed in `60eb685`; its own
  workpad paths were hand-fixed because it was scaffolded before the fix.
- 2026-12-14: Synced main with origin/main. Result: clean. HEAD: 60eb685
- 2026-12-14: `todo → in_progress`.
- 2026-12-14: Intake found one more instance of the same defect beyond the
  handoff: both workpad templates say `belongs in US-XXX.md`. Folded into
  AC1/AC4 (same class, same fix); the high-risk workpad gets bundle file
  names instead, because a bundle has no `<ID>-<slug>.md`.
- 2026-12-14: Red: `TESTS_ONLY=new_story_paths bash tests/run.sh` failed on
  the unfixed tree with `docs/stories/US-901-path-probe.md names
  docs/stories/US-901.workpad.md, which new-story.sh did not create`.
- 2026-12-14: Green after the `new-story.sh` substitution and template
  wording. `--help` range moved from `2,11p` to `2,13p` (header grew).
- 2026-12-14: Mutation: removing the three path `sed -e` expressions (a
  Python edit that asserted the target appeared exactly once; `grep -c
  'workpad\.md'` read 0 after it) made the case fail again with the same
  message; the generator was restored from a copy.
- 2026-12-14: AC4 sweep: the remaining hits are the template placeholders
  (D1) and the deprecated `harness-git-land`. `validate.sh quick` with
  shellcheck on `PATH`: `tests/run.sh: all 41 case(s) passed.`,
  `=== validate:quick passed ===` (no skipped check).

- 2026-12-14: `harness-supervise` (fresh subagent) on `7d3b5d0..48c7669`:
  every touched file declared; reran `new_story_paths` (ok) and the
  mutation (killed, file restored, tree clean); no ledger defect. Open
  for the human: D1 ratification (AC4 text was reworded in `48c7669`
  before ratification, marked "Scope clarified by D1"). Pending by timing:
  Linux CI (after push) and packet `## Evidence` (at close).
- 2026-12-14: `in_progress → human_review`.
- 2026-12-14: Human approved the story in chat and ratified D1.
  `human_review → merging`.
- 2026-12-14: Pushed `7d3b5d0..1bb1371` after a green pre-push gate (41
  cases); Linux CI run 49212657998 green. `merging → done`.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
