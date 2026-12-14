# US-026 Workpad Path From Generator

## Status

done

<!-- State machine — transition only when the gate is fully met:
  todo         → in_progress  : agent fills in US-026-workpad-path-from-generator.workpad.md (new-story.sh created it), runs pull skill, begins implementation
  in_progress  → human_review : workpad checked, validation green, deviations recorded + ratified, no uncommitted changes
  human_review → merging      : human approves in chat, recorded in workpad Notes
  human_review → rework       : human posts actionable feedback
  rework       → in_progress  : agent resets workpad, re-implements
  merging      → done         : pushed to origin/main, test matrix updated, Evidence complete
  any          → blocked      : external blocker documented, human action needed
-->

## Lane

normal

Risk flags: Existing behavior (the shipped `scripts/new-story.sh` and the
story templates change what every new packet says), Weak proof
(`new-story.sh` has no committed test). No hard gate applies: no validation
requirement is removed and no gate changes its exit code.

## Product Contract

A packet that `scripts/new-story.sh` scaffolds names only story files that
exist. Today the generator creates the workpad as
`docs/stories/<ID>-<slug>.workpad.md` (high-risk:
`docs/stories/<ID>-<slug>/workpad.md`), but the templates name
`US-XXX.workpad.md` / `US-XXX/workpad.md` and the generator replaces only
`US-XXX`, so the packet points at `<ID>.workpad.md`, a file that does not
exist. The workpad template's own comment has the same defect
(`belongs in US-XXX.md`).

After this story, the generator writes the real paths into the files it
creates, so the wrong name cannot be produced (Growth Rule rung 1,
Structure). The templates, `harness-git-pull`, `harness-supervise`, the README
and `docs/HARNESS.md` describe what the generator really does: it creates the
workpad with the packet, and the agent fills it in at `todo → in_progress`.

This promotes the garden ledger row `template-workpad-path-wrong` (count 9,
human decision 2026-12-14). Backlog: "Story Templates Name a Workpad File
That new-story.sh Does Not Create". The 9 old packets that carry the wrong
name stay as they are (human decision 2026-12-14: history).

## Relevant Product Docs

- `docs/HARNESS.md` → `### State Machine` (`todo → in_progress` gate)
- `docs/GARDEN_LEDGER.md` row `template-workpad-path-wrong`
- `docs/HARNESS_BACKLOG.md` item "Story Templates Name a Workpad File That
  new-story.sh Does Not Create"

## Acceptance Criteria

- AC1: `new-story.sh <ID> <slug>` creates a packet and workpad in which every
  story-file reference that starts with `<ID>` and ends in `.md` resolves to
  a file that exists under `docs/stories/`. The packet names
  `<ID>-<slug>.workpad.md` in its state-machine comment and its `## Workpad`
  section, and the workpad names `<ID>-<slug>.md`.
- AC2: `new-story.sh <ID> <slug> --high-risk` creates a bundle in which every
  such reference resolves to a file that exists; the execplan names
  `<ID>-<slug>/workpad.md` in both places.
- AC3: A `tests/run.sh` case, registered in `ALL_CASES`, proves AC1 and AC2.
  It fails on the pre-fix generator and templates, and a mutation that
  removes the generator's path substitution makes it fail again.
- AC4: No shipped file outside `docs/templates/` still describes the workpad
  as `US-XXX.workpad.md`, `US-XXX/workpad.md` or the packet as `US-XXX.md`,
  and no shipped file says the agent *creates* the workpad at
  `todo → in_progress`. In `docs/templates/` those three forms stay as
  generator placeholders; AC1 and AC2 prove they resolve. Excluded: the
  deprecated `harness-git-land` skill (kept as reference only), decision
  records and old plans (history), and the 9 old packets. (Scope clarified
  by D1.)

## Design Notes

- Commands: `bash scripts/new-story.sh <ID> <slug> [--high-risk]`
- Domain rules: the generator already knows `$ID` and `$SLUG` and validates
  both as `[A-Za-z0-9-]`, so they are safe inside a `sed` replacement.
  Path-shaped placeholders are substituted before the generic `US-XXX`
  substitution; once `US-XXX` is replaced, the path form can no longer be
  matched.

## Invariants & Flex

- `[INVARIANT]` `new-story.sh`'s usage, arguments, output file layout and
  refuse-to-overwrite behavior do not change.
- `[INVARIANT]` AC3's proof method: a `tests/run.sh` case that runs the real
  generator in a fixture and resolves every reference it emits.
- `[INVARIANT]` The generic `US-XXX` → `<ID>` substitution stays (the
  `US-XXX-artifacts/` folder name and headings depend on it).
- `[FLEX]` How the generator expresses the path substitution (extra `sed -e`
  expressions, a separate placeholder token), the case name, and the exact
  wording of the aligned prose.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

```files
scripts/new-story.sh
docs/templates/story.md
docs/templates/story.workpad.md
docs/templates/high-risk-story/execplan.md
docs/templates/high-risk-story/workpad.md
.claude/skills/harness-git-pull/SKILL.md
.claude/skills/harness-supervise/SKILL.md
README.md
docs/HARNESS.md
tests/run.sh
docs/stories/US-026-workpad-path-from-generator.md
docs/stories/US-026-workpad-path-from-generator.workpad.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `TESTS_ONLY=new_story_paths bash tests/run.sh`: red before the fix, green after; red again under a mutation that drops the path substitution |
| Integration | `bash scripts/validate.sh quick` ends `=== validate:quick passed ===` with shellcheck on `PATH`; full `tests/run.sh` case count goes from 40 to 41 |
| E2E | |
| Platform | Linux CI `quick.yml` green on the pushed range |
| Release | |
| Model/Property | Not needed: no state machine or protocol is owned by this story |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- A planned interface, signature, dependency, or data model does not work as
  specified and must change.
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.
- The only way to make something pass is a workaround, `TODO`/`FIXME`/`HACK`,
  or a suppressed warning / type error.
- An architecture constraint must be bent.

## Harness Delta

- `scripts/new-story.sh` substitutes the real story paths (Structure rung).
- Ledger row `template-workpad-path-wrong` moves to `promoted-structure` at
  close.

## Workpad

Execution state lives in
`docs/stories/US-026-workpad-path-from-generator.workpad.md`. `new-story.sh`
created it with this packet; the agent fills it in at the
`todo → in_progress` transition and updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Commits `60eb685` (packet, backlog item, ROADMAP item), `48c7669`
  (generator, templates, aligned prose, case), `92fd9fc` (supervise result),
  `1bb1371` (approval, D1 ratified).
- Pushed: 7d3b5d0..1bb1371 to origin/main on 2026-12-14.
- Unit (AC1–AC3): `TESTS_ONLY=new_story_paths bash tests/run.sh` failed on
  the unfixed tree (`docs/stories/US-901-path-probe.md names
  docs/stories/US-901.workpad.md, which new-story.sh did not create`) and
  passes after the fix. Removing the three path `sed -e` expressions makes
  it fail again with the same message. Reproduced by harness-supervise.
- AC4: the remaining `US-XXX` path forms in shipped files are the
  `docs/templates/` placeholders (D1, ratified) and the deprecated
  `harness-git-land`.
- Integration: `validate.sh quick` with shellcheck on `PATH`:
  `tests/run.sh: all 41 case(s) passed.`, `=== validate:quick passed ===`.
- Platform: Linux CI run 49212657998 on `1bb1371` green:
  `ok: shellcheck: shell gates clean`, `ok: new_story_paths`,
  `all 41 case(s) passed.`, `=== validate:quick passed ===`.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-026-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
