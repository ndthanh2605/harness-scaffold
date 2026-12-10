# US-019 Status Gate L0 Check

## Status

done

<!-- State machine — transition only when the gate is fully met:
  todo         → in_progress  : agent creates US-019.workpad.md from template, runs pull skill, begins implementation
  in_progress  → human_review : workpad checked, validation green, deviations recorded + ratified, PR linked, no uncommitted changes
  human_review → merging      : human approves PR
  human_review → rework       : human posts actionable feedback
  rework       → in_progress  : agent resets workpad, re-implements
  merging      → done         : PR merged, test matrix updated, Evidence complete
  any          → blocked      : external blocker documented, human action needed
-->

## Lane

normal

## Product Contract

`scripts/harness-check.sh` fails when a closure claim runs ahead of the story
it names, so "is the story status at the correct gate?" is answered by L0
instead of by prose. Source: ledger row `status-gate-prose` (count 3, the
US-018 slip in `0a00ac2`), `docs/ROADMAP.md` Phase 2b (human decision
2026-12-10), backlog "Task Loop Step 6 Questions Are Prose That Checks Could
Answer".

## Relevant Product Docs

- `docs/HARNESS.md` → `## Validation Ladder` (what `harness-check.sh` checks)
- `docs/HARNESS.md` → `### State Machine`
- `docs/GARDEN_LEDGER.md` row `status-gate-prose`

## Acceptance Criteria

- AC1: A `done` story packet (normal `story.md` or high-risk `execplan.md`)
  whose `## Evidence` section has a line reading only `Pending` (optionally
  `- ` before it, `.` after it, any case) fails, naming the packet and the
  fix.
- AC2: A `docs/HARNESS_BACKLOG.md` item whose `### Status` starts with
  `implemented` fails when its status text names a story ID (`US-NNN`) whose
  packet exists and is not `done`, naming the item title, the story, its
  status and the fix.
- AC3: A `docs/ROADMAP.md` item ticked `- [x]` (the line and its indented
  continuation lines) fails when it names a story ID whose packet exists and
  is not `done`, naming the roadmap line, the story, its status and the fix.
- AC4: A story ID with no packet in `docs/stories/` is ignored by AC2/AC3,
  and a missing `docs/ROADMAP.md` or `docs/HARNESS_BACKLOG.md` skips that
  rule, so a consumer repo and the `tests/run.sh` base fixture stay green.
- AC5: Each of AC1–AC3 has a `tests/run.sh` fixture that fails before the
  fix and passes after it, plus a passing control (the same claim with the
  story `done`).
- AC6: `CLAUDE.md` Task Loop step 6 no longer asks "Is the story status at
  the correct state-machine gate for where work stands?"; the judgment
  questions stay. `docs/HARNESS.md` and `scripts/README.md` list the new
  rule where they list what `harness-check.sh` validates.
- AC7: `bash scripts/validate.sh quick` is green on this repo.

## Design Notes

- Domain rules: story ID → packet map built from the packet lists
  `harness-check.sh` already collects (`normal_stories`, `hr_execplans`);
  the ID is the `US-[0-9]+` prefix of the file or bundle folder name.
- Every message states the fix, like the existing `viol` lines.
- Out of scope (backlog item stays open for these): the "correct skill per
  git operation" and "workpad updated throughout" questions, and a `done`
  packet whose `## Evidence` still holds the template placeholder text.

## Invariants & Flex

- `[INVARIANT]` New rules live in `scripts/harness-check.sh` and report
  through `viol` (L0, exit non-zero); none is a `warn`.
- `[INVARIANT]` No existing check is removed or weakened.
- `[INVARIANT]` AC proof method: `tests/run.sh` fixtures run by
  `validate.sh quick`.
- `[FLEX]` Function names, awk vs grep parsing, message wording (as long as
  it names file, story and fix).

## Declared Files

```files
scripts/harness-check.sh
tests/run.sh
CLAUDE.md
docs/HARNESS.md
scripts/README.md
docs/stories/US-019-status-gate-l0-check.md
docs/stories/US-019-status-gate-l0-check.workpad.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `TESTS_ONLY="status_gate_pending_evidence status_gate_backlog_claim status_gate_roadmap_claim" bash tests/run.sh` green; each case red against the pre-change `harness-check.sh` |
| Integration | `bash scripts/harness-check.sh` green on this repo (real ROADMAP, backlog, 19 packets) |
| E2E | n/a |
| Platform | Linux CI run of `validate.sh quick` (`.github/workflows/quick.yml`) green on the pushed head |
| Release | `bash scripts/validate.sh quick` green |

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
- The real ROADMAP or backlog trips the new rule on a historical entry (fix
  the data only if the claim is genuinely false; otherwise stop and ask).

## Harness Delta

Promotes ledger row `status-gate-prose` from `proposed` to `promoted-L0`,
and deletes the prose question the check replaces.

## Workpad

Execution state lives in `docs/stories/US-019-status-gate-l0-check.workpad.md`.

## Evidence

- Red first: the three new `tests/run.sh` cases against the pre-change
  `harness-check.sh` each failed `expected exit 1, got 0`; green after.
- Replay of the real slip: the new script on `git archive 0a00ac2` reports
  `docs/HARNESS_BACKLOG.md: 'No CI Runs the Harness Gates on a Second
  Platform' is implemented but names US-018, which is in_progress` and
  `docs/ROADMAP.md:114: ticked [x] but names US-018, which is in_progress`;
  the old script passes on the same tree.
- `bash scripts/harness-check.sh` on this repo: 19 packets, no violations.
- CI run 48585995763 on `553e7c7` red (shellcheck SC1010/SC2016 in the new
  test cases); CI run 48586943727 on `7d551c0` green: shellcheck 0.11.0
  clean, 28/28 cases.
- `bash scripts/validate.sh quick` green locally (shellcheck `skip:`).
- Pushed: `75663b8..553e7c7` and `553e7c7..7d551c0` to origin/main on
  2026-12-10; then `7d551c0..58a6dea` (evidence; CI run 48587793559
  green) and `58a6dea..4f35bbf` (supervise record).
- `harness-supervise` (fresh agent) reran every proof; no defect, no
  ledger write. Its scope edges went to backlog "Status-Gate Check Misses
  Common Spellings" (tiny follow-up).
- Human approved in chat on 2026-12-10, with the recommendation: context
  mentions of a story still fail (accepted), TEST_MATRIX and the ledger
  stay outside the rule, edges go to the follow-up.
