# US-104 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-104-template-boilerplate.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/us-104@2a1e8b5`

## Plan

- [x] Trim `story.md` (Stop Conditions one line, no `## Workpad`) and
  `high-risk-story/execplan.md` (pointer line, no `## Workpad`).
- [x] Drop the AC and Validation mirrors from `story.workpad.md`.
- [x] `harness-git-pull` and `principle-default-posture`: record a sync only
  when it resolved a conflict.
- [x] `CLAUDE.md`, `harness-intake`, `docs/ADOPTION.md`: every non-trivial task;
  tiny work states `Lane: tiny`.
- [x] `tests/run.sh`: case `templates_no_boilerplate`; `new_story_paths` no
  longer expects a workpad pointer in the packet or execplan.

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — docs/HARNESS.md wording changed after landing  (status: ratified)
- Planned: leave `docs/HARNESS.md` alone (a sibling story owned it).
- Actual / proposed: after the sibling landed, the orchestrator changed two
  lines: the `in_progress → human_review` gate ("Workpad Plan checked off and
  each acceptance criterion verified") and Default Posture item 3 ("Record a
  sync in workpad Notes only when it resolved a conflict").
- Crosses invariant: Declared Files.
- Why: both lines restated the workpad AC mirror and the per-sync record that
  this story removes.
- Resolution: ratified by the orchestrator on 2026-12-26 (decided by the
  orchestrator); `docs/HARNESS.md` added to Declared Files.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-26: Speed mode. Verification deferred to one final orchestrator
  pass; only `bash -n tests/run.sh` was run.
- 2026-12-26: Decided by the orchestrator's delegate: the high-risk
  `workpad.md` keeps `## Acceptance Criteria` and `## Validation`, since a
  high-risk bundle holds its ACs nowhere else (`harness-check.sh` does not
  require them in `execplan.md` for that reason); they are not mirrors there.
- 2026-12-26: Decided by the orchestrator's delegate: `## Stop Conditions`
  keeps its heading with the one line, so extra conditions have a place; the
  execplan keeps its human-confirmation list (high-risk content, not
  boilerplate) and only drops the restated protocol triggers.
- 2026-12-26: Decided by the orchestrator's delegate: "trivial" is defined by
  pointing at `docs/FEATURE_INTAKE.md` → `### Tiny`; no new lane.
- 2026-12-26: Decided by the orchestrator's delegate: `scripts/new-story.sh` is
  not changed; its workpad-path substitutions are now unused but harmless.
- 2026-12-26: `docs/HARNESS.md` (owned by a sibling story) needs two lines
  changed, handed to the orchestrator: line 166 "Workpad Plan + AC checked off"
  and line 256 "Record the sync result in workpad Notes."

## Confusions

<!-- only include when something was genuinely unclear during execution -->
