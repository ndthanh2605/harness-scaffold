# US-095 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-095-story-id-one-shape.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-095@934d6d5` (branch
`US-095-story-id-one-shape`).

HEAD: 934d6d5

## Plan

- [x] 1 `list-packets.sh`: `lp_id_shape` / `lp_epic_shape` as the one definition; `--ids`
- [x] 2 `harness-check.sh`: packet IDs and epics from `--ids`; epic shape to the evidence awk with `-v`; `story_cite_re` note
- [x] 3 `harness-check.sh` `ev_declared`: mark the normal packets for the awk (`n=1` / `n=0` operands)
- [x] 4 `deviations.sh`: IDs from `--ids` (`DV_IDS`), epic `E` only, `wantepic` from bash
- [x] 5 `.harness/deviation-scan.example`: IDs and epics from `--ids`
- [x] 6 `new-story.sh`, `story-worktree.sh`: comments naming the one definition (their literals already match it)
- [x] 7 `tests/run.sh`: cases `packet_lister_ids`, `story_id_shape_one`, `evidence_stale_bundle_document_id_name`; `deviations_filter_story` updated; all three registered in `ALL_CASES`
- [x] 8 `scripts/README.md`, ledger row, matrix row
- [ ] 9 Verification (deferred to the orchestrator's one final pass, speed mode)

## Acceptance Criteria

- [ ] AC1 `--ids` (case `packet_lister_ids`)
- [ ] AC2 harness-check reads `--ids` (existing harness-check, duplicate-ID, claim and evidence cases)
- [ ] AC3 deviations.sh / deviation-scan read `--ids`; `--story` epic `E` only
- [ ] AC4 L1 case `story_id_shape_one`
- [ ] AC5 case `evidence_stale_bundle_document_id_name`

Boxes stay open until the final pass runs the cases.

## Validation

Speed mode: no test, lint or validation was run in this story. Verification is
deferred to one final orchestrator pass:

- [ ] `TESTS_ONLY="packet_lister_ids story_id_shape_one evidence_stale_bundle_document_id_name deviations_filter_story packet_listers_agree deviation_scan_epic_branch harness_check_duplicate_ids status_gate_claim_any_id_shape evidence_stale_any_id_shape evidence_stale_bundle_and_quick" bash tests/run.sh`
- [ ] `bash scripts/validate.sh quick` (full suite, message trace, shellcheck, harness-check)
- [ ] Red-before (optional backfill): `evidence_stale_bundle_document_id_name` should fail on `main`'s `harness-check.sh` (phase-2.md attributed to itself); `story_id_shape_one` should fail on `main` (`[Ee][0-9]+` and `e[0-9]+` in deviations.sh, `E[0-9]` in harness-check.sh's evidence awk)

## Decisions

Decided by the orchestrator (recorded as given):

- O-1 Epic case: `E` only (uppercase), as every reader but `deviations.sh`
  took; `deviations.sh --story` now refuses `e07-US-007` (exit 2, the usual
  "must look like" message). The ID part is still compared ignoring case
  (`--story E08-us-007` matches). `deviations_filter_story` changed accordingly.
- O-2 Structure first: `list-packets.sh` prints the ID and epic of each packet
  (`--ids`) so callers stop parsing names; in `harness-check.sh` the shape goes
  to the awk with `-v` instead of a duplicated literal; a comment beside
  `STORY_ID_RE` says why `story_cite_re` stays `US-[0-9]+`.
- O-3 Where the shared lister cannot serve (a command argument, a branch name,
  a `Blocked By` line, a closure claim are not listed paths), an L1 case greps
  every story-ID / epic shape literal in `scripts/*.sh` and `.harness/*.example`
  and fails unless it is the one shape.
- O-4 `ev_declared`: the awk is told which files are normal packets, not
  guessed from the name; a case with a bundle document `phase-2.md`.
- O-5 No change to which packets count as stories.

Decided here (open choices):

- D-a `--ids` line format `<path>\t<ID>\t<epic>` with `-` for none: bash
  `IFS=$'\t' read` merges empty fields (a tab is IFS whitespace), so an empty ID
  next to an epic would shift; `-` can be neither an ID nor an epic. Path first,
  so the byte-order sort is the same as for paths alone. A bundle's ID is its
  folder's (`US-003-b/execplan.md` -> `US-003`; `plan-v2/execplan.md` -> `-`).
- D-b The default output (no `--ids`) is unchanged, so `harness-doctor.sh`,
  `story-worktree.sh` (which sources the lister and keeps a fallback for an
  older copy) and any consumer copy of `.harness/deviation-scan` built from the
  old example keep working; only `harness-check.sh`, `deviations.sh` and the
  example ask for `--ids`.
- D-c The definition is `lp_id_shape='[A-Za-z]+-[0-9]+'` and
  `lp_epic_shape='E[0-9]+'`; `lp_id_re` and `lp_epic_re` are built from them
  (each now with a group, so `lp_keep` takes the ID and epic from
  `BASH_REMATCH[1]`).
- D-d Scripts are not made to source `list-packets.sh` for the shapes:
  `new-story.sh`, `deviations.sh` and the example run standalone, and
  `story-worktree.sh` parses its argument before it finds the lister (and keeps
  working with an older lister). Their literals are the one shape, checked by
  `story_id_shape_one`; a comment in each points at the definition.
  `story-worktree.sh` `lookup_packet` still reads the epic from a listed path
  (it uses `list_packets_ref`'s plain lines, kept for the older-lister
  fallback); its literal is the canonical one.
- D-e `harness-check.sh` keeps `STORY_ID_RE` (closure claims scan free text)
  and adds `EPIC_RE` (the matrix-row epic test in the evidence awk, passed with
  `-v epic_re`); `story_id` is now a lookup in `pk_id`, and the duplicate-ID
  scope and evidence epic come from `pk_epic`.
- D-f `ev_declared` marks the normal packets with awk command-line assignments:
  `n=1` before the normal packets, `n=0` before the bundle documents (POSIX awk
  operands, no extra process, no list to pass). Every packet path starts with
  `docs/`, so none is read as an assignment. With this the awk holds no ID
  shape at all, so the `-v STORY_ID_RE` of the backlog item is not needed there.
- D-g `deviations.sh`: the awk gets the `--ids` lines in `DV_IDS` and whether
  `--story` names an epic in `DV_WANTEPIC` (computed by bash from the
  validated argument), so the awk holds no shape literal (it had `/^E[0-9]+/`,
  `/^[A-Za-z]+-[0-9]+/` and `/^e[0-9]+-/`). A bundle folder whose name has no
  ID still names its entries by the folder, as before.
- D-h `story_id_shape_one` reads the definition from `list-packets.sh`
  (`lp_id_shape='...'`, `lp_epic_shape='...'`), finds every literal shaped like
  an ID (`[class]+-[0-9]+`) or an epic (`[Ee]`/`E`/`e` then `[0-9]`) in
  `scripts/*.sh` and `.harness/*.example` except `list-packets.sh` (which also
  holds coarse globs `E[0-9]*` before `lp_keep` applies the shape), and fails
  on any match that is not one of the two. It also fails when nothing matches,
  so a pattern that stops matching cannot pass silently.
- D-i `scripts/README.md` documents `--ids` and the definition (it describes
  the lister's output).

## Deviations

None.

## Notes

- 2026-12-26: implemented in speed mode on branch `US-095-story-id-one-shape`;
  no test or validation run here (deferred to the orchestrator's final pass).
  Backlog status, archive and `docs/ROADMAP.md` are left to the orchestrator.

## Backfill review (2026-12-26)

Independent supervise (fresh subagent, read-only): Declared Files match c878dcf; AC1-AC5 met. Red-before at 934d6d5 with the current suite: `packet_lister_ids`, `story_id_shape_one` (with the new lister copied in it caught deviations.sh:82, :240 and harness-check.sh:931), `evidence_stale_bundle_document_id_name` and `deviations_filter_story` all failed; all four pass on 6ec8146. Defects: `DV_IDS` env var hits E2BIG past about 128 KiB (fixed in US-098); the L1 grep has blind spots (ledger `l1-shape-grep-blind-spots`); a new harness-check with an old list-packets.sh exits 2 on a partial update (note only). The `deviations_filter_story` fix landed under the US-096/097 label in a984fcc.
