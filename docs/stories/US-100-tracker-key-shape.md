# US-100 Tracker Key Shape

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (script behaviour of the story-ID readers; the L3 choice, widen rather
than document the limit, was decided by the human 2026-12-26)

## Blocked By

None.

## Product Contract

PR mode says the story ID is the team's tracker key, but the one story-ID shape
`[A-Za-z]+-[0-9]+` refused common keys such as Jira `R2D2-45` or `MY_PROJ-1`.
The human decided (2026-12-26, L3) to widen the shape, not to document the
limit. The story ID is now a letter, then letters, digits or `_`, a dash and
digits: `[A-Za-z][A-Za-z0-9_]*-[0-9]+`. Every reader takes it: `new-story.sh`,
`list-packets.sh` (`lp_id_shape`, the one definition), `harness-check.sh`,
`deviations.sh`, `story-worktree.sh` and `.harness/deviation-scan`.

An ID starts with a letter, so the epic prefix stays unambiguous: `E07-US-007`
and `E07-R2D2-45` are epic `E07` and the ID after it, while `E12-34` (a digit
after `E12-`) is an ID with no epic. Widening changes which files count as
packets: a name such as `E12-34-key.md` or `R2D2-45-x.md` is now a packet.

## Relevant Product Docs

- `docs/HARNESS.md` → `### State Machine`, **Git mode** (PR-mode table)
- `docs/ADOPTION.md` → Optional: PR Mode
- `docs/GLOSSARY.md` → Story ID
- `scripts/README.md` → `new-story.sh`
- `docs/HARNESS_BACKLOG.md` → "Tracker Keys With Digits or Underscores Are Refused"

## Acceptance Criteria

- AC1: `lp_id_shape` is `[A-Za-z][A-Za-z0-9_]*-[0-9]+` and every checked copy
  (`deviations.sh`, `harness-check.sh`, `new-story.sh`, `story-worktree.sh`,
  `.harness/deviation-scan.example`) spells it letter for letter;
  `story_id_shape_one` still catches any other spelling, including the old one.
- AC2: `new-story.sh`, `list-packets.sh --ids`, `harness-check.sh` (duplicate
  IDs, closure claims), `deviations.sh --story`, `story-worktree.sh` (argument,
  `## Blocked By`, branch and folder names) and `.harness/deviation-scan`
  (story branch) take `R2D2-45`, `MY_PROJ-1` and `E12-34`; `E07-R2D2-45` parses
  as epic `E07` and `R2D2-45`.
- AC3: an ID that starts with a digit or `_` (`2X-1`, `_A-1`) is still refused.
- AC4: the evidence check reads `PROJ-1`'s matrix row only where no letter,
  digit or `_` comes before the ID, so `MY_PROJ-1`'s row is not `PROJ-1`'s.
- AC5: the docs that state the PR-mode ID say which keys fit; shipped text cites
  no US-number, ledger id or ROADMAP.

## Design Notes

- Epic versus ID: an ID starts with a letter and holds one dash, so
  `E<digits>-` is an epic prefix only when a letter follows. The anchored
  regexes already backtrack to "no epic" (`E12-34`); `names_story` in
  `story-worktree.sh` split any `E<digits>-` off a branch or folder name, and now
  requires a letter after it (decided by the agent).
- The matrix-row boundary in the evidence check gains `_`, like `check_claim`
  already had (decided by the agent): with `_` inside IDs, `MY_PROJ-1` would
  otherwise count as `PROJ-1`'s row.
- `story_id_shape_one` reads a run of bracket classes before `-[0-9]`, so the
  whole widened shape is one hit; the test-only CRLF allowlist of
  `<ID>-artifacts/` takes the same shape.
- The `## Blocked By` reader keeps its trailing `[^A-Za-z0-9]` note boundary:
  `- US-1_x` stays US-1 with a note, as before (decided by the agent).

## Invariants & Flex

- `[INVARIANT]` The story-ID shape is `[A-Za-z][A-Za-z0-9_]*-[0-9]+` (decided
  by the human 2026-12-26); the epic shape stays `E[0-9]+`.
- `[INVARIANT]` `lp_id_shape` in `scripts/list-packets.sh` stays the one
  definition; copies are letter for letter (`story_id_shape_one`).
- `[INVARIANT]` Messages and exit codes of the scripts are unchanged.
- `[INVARIANT]` Shipped text cites no US-number, ledger id or ROADMAP.
- `[FLEX]` Comment wording, test fixture layout and case names.

## Declared Files

```files
scripts/list-packets.sh
scripts/deviations.sh
scripts/harness-check.sh
scripts/new-story.sh
scripts/story-worktree.sh
.harness/deviation-scan.example
scripts/README.md
tests/run.sh
docs/HARNESS.md
docs/ADOPTION.md
docs/GLOSSARY.md
docs/HARNESS_BACKLOG.md
docs/TEST_MATRIX.md
docs/stories/US-100-tracker-key-shape.md
docs/stories/US-100-tracker-key-shape.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a (shell scripts; proof is at the integration layer) |
| Integration | new cases `story_id_tracker_keys`, `story_id_tracker_keys_worktree`, `story_id_tracker_keys_matrix_row` red at bf52742 and green after; the affected existing cases (`story_id_shape_one`, `packet_lister_ids`, `deviations_*`, `new_story_*`, `story_worktree_*`, `deviation_scan_*`) green; `bash scripts/harness-check.sh` passes |
| E2E | n/a |
| Platform | n/a |
| Release | n/a |
| Model/Property | n/a |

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

The story-ID shape takes tracker keys with digits or `_`; `docs/GLOSSARY.md`
gains a Story ID entry; the backlog item is accepted (close-out to
`implemented` is left to the orchestrator).

## Workpad

Execution state lives in `docs/stories/US-100-tracker-key-shape.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Red before: the new cases `story_id_tracker_keys` and
  `story_id_tracker_keys_worktree` fail against the scripts of bf52742 (a
  scratch worktree at bf52742 with this branch's `tests/run.sh`): "ID 'R2D2-45'
  should look like US-001" and "... should look like US-007". With only the
  `names_story` fix reverted, `story_id_tracker_keys_worktree` fails at "path
  E12-34: no worktree for E12-34"; with only the matrix-row `_` reverted,
  `story_id_tracker_keys_matrix_row` fails (no evidence warning).
- Green: `TESTS_ONLY="<89 cases>" bash tests/run.sh` on Git Bash: 86 case(s)
  passed, 3 not applicable here (Linux-only), 3m53s. The list: every
  `story_worktree_*`, `deviation_scan_*`, `deviations_*`, `new_story_*`,
  `git_mode_*` and `script_conventions*` case, `story_id_shape_one`,
  `story_id_citation`, `packet_lister_ids`, `packet_listers_agree`,
  `status_gate_claim_any_id_shape`, `evidence_stale_any_id_shape`,
  `evidence_stale_bundle_document_id_name`, `harness_check_duplicate_ids`,
  `harness_check_linked_epics`, `no_committed_crlf`, and the three new cases.
- `shellcheck` on the six touched scripts and `tests/run.sh`: clean.
- `bash scripts/harness-check.sh` in the worktree: "ok: harness-check passed —
  100 story packet(s) validated, no violations".
- Not run here: the full `scripts/validate.sh quick` (the orchestrator's final
  pass).
- Independent `harness-supervise`: not clean on d4d17cf (the evidence check's unanchored epic match read the `E1` inside `CODE1-5` as an epic); fixed in 5a335a6 (case `story_id_tracker_keys_epic_row`); re-check clean. Widening the shape was decided by the human (2026-12-26); `human_review → merging` approved by the orchestrator after the clean pass, under the user's go-ahead.
- Orchestrator final pass: Git Bash `validate.sh quick` on 5c593a9: 199 passed, 5 n/a, shellcheck clean; `bash scripts/wsl-gate.sh quick` on 5d2a98f: 192 passed, 12 n/a; pushed bf52742..5d2a98f; Linux CI run 51922853916: 202 passed, 2 n/a.
