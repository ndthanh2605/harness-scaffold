# US-100 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-100-tracker-key-shape.md. -->

**Environment:** `windows:F:/Projects/harness-scaffold.worktrees/us-100@bf52742`

## Plan

- [x] 1 Widen `lp_id_shape` and every checked copy (`deviations.sh`,
  `harness-check.sh`, `new-story.sh`, `story-worktree.sh` x2,
  `.harness/deviation-scan.example` x2).
- [x] 2 Epic ambiguity: `names_story` takes `E<digits>-` as an epic only before
  a letter; the anchored regexes already backtrack (`E12-34` is an ID).
- [x] 3 Evidence check matrix-row boundary takes `_`.
- [x] 4 `story_id_shape_one` reads a run of bracket classes; the test-only CRLF
  allowlist takes the new shape.
- [x] 5 New cases, red at bf52742, green after.
- [x] 6 Docs: HARNESS Git mode table, ADOPTION PR mode, GLOSSARY Story ID,
  scripts/README; backlog item accepted.

## Acceptance Criteria

- [x] AC1 one shape, copies letter for letter (`story_id_shape_one` green; it
  still matches the old `[A-Za-z]+-[0-9]+` spelling as a hit, so a stale copy fails)
- [x] AC2 tracker keys accepted by every reader
- [x] AC3 `2X-1`, `_A-1` refused
- [x] AC4 matrix row boundary
- [x] AC5 docs; no US-number, ledger id or ROADMAP in shipped text

## Validation

- [x] Red before: the three new cases against the scripts of bf52742 (a
  scratch worktree at bf52742 with this branch's `tests/run.sh`):
  `story_id_tracker_keys` failed ("new-story.sh R2D2-45 droid: expected exit 0,
  got 1 ... should look like US-001"), `story_id_tracker_keys_worktree` failed
  ("start R2D2-45 ... should look like US-007"); with only the `names_story`
  fix reverted, `story_id_tracker_keys_worktree` failed at "path E12-34 ... no
  worktree for E12-34"; with only the matrix-row `_` reverted,
  `story_id_tracker_keys_matrix_row` failed ("harness-check passed" where the
  warning was expected).
- [x] Green: `TESTS_ONLY="<89 cases>" bash tests/run.sh` — 86 passed, 3 n/a
  (Linux-only), 3m53s, Git Bash. Cases: every `story_worktree_*`,
  `deviation_scan_*`, `deviations_*`, `new_story_*`, `git_mode_*`,
  `script_conventions*` case plus `story_id_shape_one`, `story_id_citation`,
  `packet_lister_ids`, `packet_listers_agree`, `status_gate_claim_any_id_shape`,
  `evidence_stale_any_id_shape`, `evidence_stale_bundle_document_id_name`,
  `harness_check_duplicate_ids`, `harness_check_linked_epics`,
  `no_committed_crlf` and the three new cases.
- [x] `shellcheck` on the six touched scripts and `tests/run.sh`: clean.
- [x] `bash scripts/harness-check.sh` (see Evidence).
- [ ] Full `scripts/validate.sh quick`: left to the orchestrator's final pass
  (at most two full suites on this machine).

## Deviations

None.

## Notes

- 2026-12-26: todo → in_progress. Worktree
  `F:/Projects/harness-scaffold.worktrees/us-100` on branch
  `us-100-tracker-key-shape` from bf52742 (branch name given by the
  orchestrator). HEAD: bf52742.
- Decision (L3, decided by the human 2026-12-26): widen the story-ID shape to
  `[A-Za-z][A-Za-z0-9_]*-[0-9]+`, do not just document the limit.
- Decision (decided by the agent): an ID starts with a letter, so `E<digits>-`
  is an epic only before a letter; `names_story` gets that rule, the anchored
  parsers already had it by backtracking. `E12-34` is an ID; `E07-45-x.md` at
  the top level is now a packet with ID `E07-45` (before, not a packet).
- Decision (decided by the agent): the evidence check's matrix-row boundary
  excludes `_` before the ID, as `check_claim` already did.
- Decision (decided by the agent): the `## Blocked By` trailing note boundary
  `[^A-Za-z0-9]` is kept; `- US-1_x` still reads US-1 and a note.
- Decision (decided by the agent): skills (`harness-git-worktree`,
  `harness-intake/references/open-decisions.md`) only give `PROJ-123` as an
  example and state no shape, so they are unchanged.
- Known limit (resolved in the supervise fix below): in the evidence check an
  epic story's row was skipped when the cell held another `E<digits>` token,
  such as the key `E12-34`.
- Backlog item Status set to `accepted (human, 2026-12-26: widen)`; the close-out
  to `implemented` is the orchestrator's.

## Confusions

- The branch is `us-100-tracker-key-shape`, not the `story/<ID>-<slug>` shape the
  state machine names; used as given by the orchestrator.

## Supervise (2026-12-26)

Independent pass (harness-supervise, fresh agent) on d4d17cf, base 24c9b6a.

**Verified (L0–L2):**

- Declared Files: `git diff --name-only 24c9b6a..d4d17cf` lists 15 files, all
  in `## Declared Files`.
- Deviations: none recorded; nothing open.
- Rerun: `TESTS_ONLY="<90 cases: every story_worktree_*, deviation_scan_*,
  deviations_*, new_story_*, git_mode_*, script_conventions* case, the named
  ones and the three new cases>" bash tests/run.sh`: 87 passed, 3 not
  applicable, exit 0. `bash scripts/harness-check.sh`: "102 story packet(s)
  validated, no violations". `shellcheck` on the six scripts and
  `tests/run.sh`: clean.
- No packet change on this repo: `list-packets.sh --all --ids` of 24c9b6a and
  of d4d17cf print the same list.
- Red before, by reading: the old `^[A-Za-z]+-[0-9]+$` refuses `R2D2-45`, and
  the old `[^A-Za-z0-9]` boundary reads `MY_PROJ-1`'s row as `PROJ-1`'s.
- Probes (bash, outside the suite): `## Blocked By` reads `- E12-34` as
  `E12-34`, `- E07-R2D2-45-epic: x` as epic E07 and `R2D2-45`, `- E1_X-2` as
  `E1_X-2`; the `story-worktree.sh` argument regex splits `E07-E1-2` into E07
  and `E1-2` and keeps `E12-34`, `E1_X-2` whole; the deviation-scan branch parse
  reads `story/E12-34-key` and `story/E1_X-2-y` with no epic,
  `story/E07-E1_X-2-y` as E07. `US-1-2fa-login.md` is `US-1` (an ID holds one
  dash). Matrix rows `(US-1)` and `US-1,` still match.
- AC1, AC2, AC3, AC5 met (shipped text cites examples only, no US-number,
  ledger id or ROADMAP).

**Needs your decision:**

- AC4/AC2 partial — evidence check, `scripts/harness-check.sh:936`: the epic
  filter tests the row cell against the unanchored `E[0-9]+`, which now also
  matches inside a widened key. An epic story whose own key holds `E<digit>`
  (`CODE1-5`, `E2E-3`, `PHASE2-1`) has its own row skipped when the row does
  not name the epic, so `harness-check` warns that `src/a.py changed after its
  docs/TEST_MATRIX.md row` although the row was renewed. Probe: E07 story
  `CODE1-5` and `E2E-3` warn, the same fixture as `US-5` does not. The
  workpad's "Known limit" names only a foreign `E12-34` token in the cell, not
  the story's own key. Warn only (exit 0), a false alarm, no missed warning.
  Ledger `epic-token-inside-key`.
- Missing or partial: the item above. Wrong: none. Not asked for: none.
- L3: the shape widening itself was the human's decision (2026-12-26); nothing
  else touches an L3 category.

### Re-check (2026-12-26)

Fix 5a335a6 (whole-token epic rule, `scripts/harness-check.sh` evidence awk),
re-checked independently.

- Probes of the new filter (awk, story US-901 in epic E07): `E07 US-901`,
  `E07-US-901`, `(E07) US-901`, `E07/US-901`, `US-901` and
  `US-901 (E12-34)` find the row; `E12 US-901`, `E12-US-901`, `(E12) US-901`,
  `E12/US-901`, `E12:US-901` skip it. Keys in epic E07: `CODE1-5`, `E2E-3`,
  `E12-34`, `E1-2`, `E5_A-1` find their row bare or as `E07-<key>`, and skip
  `E12-<key>`. A top-level `E12-34` finds `E12-34 (key)`. `E7` and `E070` for
  E07 skip, as before the fix.
- `story_id_tracker_keys_epic_row` proves it: with `harness-check.sh` of
  9ab4caf it fails at "CODE1-5's row renewed"; with 5a335a6 it passes, and
  `E02-US-6` still leaves US-6 warned.
- Rerun: `TESTS_ONLY="<every evidence_*, status_gate_*, story_id_* case>" bash
  tests/run.sh`: all 21 case(s) passed. `shellcheck scripts/harness-check.sh
  tests/run.sh`: clean.
- Note, not a defect: since this story's `_` boundary, a row spelled
  `E07_US-901` no longer names US-901 (the `_` joins it to the token); no
  matrix uses that spelling.
- Result: clean; `epic-token-inside-key` fixed.

## Supervise fixes (2026-12-26)

- `epic-token-inside-key` (LOW): the evidence check's epic filter matched an
  unanchored `E[0-9]+` in the matrix cell, so an epic story keyed `CODE1-5` or
  `E2E-3` (or a row naming the key `E12-34`) had its fresh row skipped and got
  a false "changed after its docs/TEST_MATRIX.md row" warning. Fix in
  `scripts/harness-check.sh` (evidence check only): an epic is a whole token,
  with no letter, digit or `_` before it and, after it, the end, a character
  other than a letter, digit, `_` or `-`, or `-` and a letter (`E07 US-001`,
  `E07-US-001`). The workpad's Known limit is covered by the same fix.
- New case `story_id_tracker_keys_epic_row` (epic E07 stories CODE1-5, E2E-3,
  US-5 with a row naming E12-34, and US-6 whose only renewed row is
  `E02-US-6`). Red before: with the old line, each of CODE1-5, E2E-3 and US-5
  got the false warning (each checked on its own); green after, and US-6 still
  warns.
- First attempt required `-<letter>` after the epic and broke
  `evidence_stale_bundle_and_quick`, whose rows name the epic as `E07 US-901`;
  the token rule above keeps that form.
- `TESTS_ONLY="<every evidence_*, status_gate_* and story_id_* case>" bash
  tests/run.sh`: all 21 case(s) passed (Git Bash). `shellcheck
  scripts/harness-check.sh tests/run.sh`: clean.
