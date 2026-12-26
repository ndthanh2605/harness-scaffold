# US-095 Story-ID Shape Defined in One Place

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (shipped gate and helper scripts plus suite cases; no change to which packets count as stories)

## Blocked By

None.

## Product Contract

The story-ID shape (`[A-Za-z]+-[0-9]+`) and the epic shape (`E[0-9]+`) have one
definition, `lp_id_shape` and `lp_epic_shape` in `scripts/list-packets.sh`.
`list-packets.sh --ids` prints each listed packet's (or workpad's) story ID and
epic, so `harness-check.sh`, `deviations.sh` and `.harness/deviation-scan` read
them instead of parsing file names. Where a script must read an ID that is not a
listed path (a command argument, a branch name, a `Blocked By` line, a closure
claim), it writes the same two shapes letter for letter, and a suite case fails
on any other spelling. The epic is an uppercase `E` everywhere
(`deviations.sh --story` no longer takes `e07-...`). The evidence check of
`harness-check.sh` is told which files are normal packets, so a high-risk bundle
document named like a story (`phase-2.md`) is attributed to the bundle's
`execplan.md`. Which packets count as stories does not change; the default output
of `list-packets.sh` does not change.

This is the structure prerequisite for tracker-key story IDs (the later PR-mode
story).

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "Story-ID Shape Is Defined in Six Places",
  "ev_declared Guesses a Normal Packet From the File Name"
- `docs/GARDEN_LEDGER.md` row `story-id-shape-duplicated`
- `scripts/README.md` → `list-packets.sh`

## Acceptance Criteria

- AC1: `scripts/list-packets.sh` holds the one definition (`lp_id_shape`,
  `lp_epic_shape`) and `--ids` prints `<path>\t<ID>\t<epic>` per line, `-` for
  none, for packets and workpads, in the working tree and with `--ref`; without
  `--ids` the output is unchanged. Proof: case `packet_lister_ids`.
- AC2: `harness-check.sh` takes packet IDs and epics from `--ids` (no
  name parsing in `story_id`, the duplicate-ID rule or the evidence check),
  passes the epic shape to the evidence awk with `-v`, and says beside
  `STORY_ID_RE` why `story_cite_re` stays `US-[0-9]+`. Proof: the existing
  harness-check, duplicate-ID, closure-claim and evidence cases.
- AC3: `deviations.sh` and `.harness/deviation-scan.example` read packet and
  workpad IDs and epics from `--ids`; `deviations.sh --story` takes the epic as
  `E` only (the ID still in any case). Proof: cases `packet_lister_ids`,
  `deviations_filter_story`, `deviation_scan_epic_branch`, `packet_listers_agree`.
- AC4: every story-ID or epic shape literal in `scripts/*.sh` and
  `.harness/*.example` outside `list-packets.sh` is `lp_id_shape` or
  `lp_epic_shape` letter for letter. Proof: L1 case `story_id_shape_one`.
- AC5: the evidence check attributes a bundle document's declared files to the
  bundle's `execplan.md` whatever the document's name. Proof: case
  `evidence_stale_bundle_document_id_name` (a bundle document `phase-2.md`).

## Invariants & Flex

- `[INVARIANT]` Which packets and workpads `list-packets.sh` lists, and its
  default output and exit codes.
- `[INVARIANT]` Messages and exit codes of `harness-check.sh`,
  `deviation-scan` and `deviations.sh`, except the `--story` refusal of a
  lowercase epic (decided by the orchestrator).
- `[INVARIANT]` bash 3.2 for `list-packets.sh`, `deviations.sh`,
  `new-story.sh`, `story-worktree.sh` and the deviation-scan example.
- `[FLEX]` The `--ids` line format, how harness-check marks the normal packets
  for the awk, comment wording.

## Declared Files

```files
scripts/list-packets.sh
scripts/harness-check.sh
scripts/deviations.sh
scripts/new-story.sh
scripts/story-worktree.sh
scripts/README.md
.harness/deviation-scan.example
tests/run.sh
docs/GARDEN_LEDGER.md
docs/TEST_MATRIX.md
docs/stories/US-095-story-id-one-shape.md
docs/stories/US-095-story-id-one-shape.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `tests/run.sh` cases `packet_lister_ids`, `story_id_shape_one`, `evidence_stale_bundle_document_id_name`, `deviations_filter_story` |
| Integration | Existing cases `packet_listers_agree`, `deviation_scan_epic_branch`, `harness_check_duplicate_ids`, `status_gate_claim_any_id_shape`, `evidence_stale_*` |
| E2E | `bash scripts/validate.sh quick` (one final orchestrator pass) |
| Platform | Git Bash (final pass); Linux CI |
| Release | n/a |
| Model/Property | n/a |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) when the set of
listed packets, a message or an exit code would change beyond the decided
`--story` epic case, or an assertion would have to be dropped.

## Harness Delta

`list-packets.sh --ids`; one L1 case guards the story-ID and epic shape copies.
Ledger row `story-id-shape-duplicated` updated.

## Workpad

Execution state lives in `docs/stories/US-095-story-id-one-shape.workpad.md`.

## Evidence

Cases `packet_lister_ids`, `story_id_shape_one`, `evidence_stale_bundle_document_id_name` and the updated `deviations_filter_story` pass in the final run. Phase 21 final pass (orchestrator, speed mode, 2026-12-26): Git Bash `validate.sh quick` on 7f10182 failed 4 of 186 cases (`deviations_filter_story`, `doctor_clean_install`, `doctor_lists_problems`, `cdpath_root_lookup`), fixed in a984fcc; the 4 cases then passed with shellcheck 0.12.0 clean; `bash scripts/wsl-gate.sh` on a984fcc: 174 passed, 12 n/a, exit 0; pushed 934d6d5..a984fcc; Linux CI run 51895626266 green. Red-before proofs and a per-story independent review were skipped (speed mode).
