# US-050 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-050-supervise-checks-acceptance-criteria.md. -->

**Environment:** `win-gitbash:F:/Projects/harness-scaffold.worktrees/US-050-supervise-checks-acceptance-criteria@0c86ca3`

## Plan

- [x] 1. Add the acceptance-criteria step (Step 5) to `harness-supervise/SKILL.md`;
  renumber L3 scan 6, ledger 7, report 8 and their cross-references; ledger feed
  and report name it; frontmatter description names it (`0753282`).
- [x] 2. Seed the US-045 fixture in a throwaway clone (scratchpad).
- [x] 3. Cold start: fresh agents with only the skill run the new step on it, and on
  the unseeded range as a control. Round 1 guesses fixed in `280e649`; round 2 on
  the final text.
- [x] 4. `validate.sh quick` with shellcheck; Evidence, TEST_MATRIX row.

## Acceptance Criteria

- [x] AC1 the step and its three lists (SKILL.md Step 5)
- [x] AC2 two-section report kept; met criteria under Verified, three lists under
  Needs your decision; Hard Boundary text and L3 scan unchanged (only renumbered)
- [x] AC3 ledger feed names "a criterion missing, partial or wrong"; "not asked
  for" gets no row
- [x] AC4 SKILL.md 169 lines (budget 200); no `warn:` in the quick run
- [x] AC5 cold start: seeded run lists all three seeds, no met criterion flagged

## Validation

- [x] `bash scripts/validate.sh quick` (shellcheck on PATH)
- [x] cold start on the seeded fixture and the control (Notes)

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

None.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-24: Synced story/US-050-supervise-checks-acceptance-criteria with origin/main. Result: clean (rebased over 0c86ca3). HEAD: 0c86ca3
- 2026-12-24: fixtures (throwaway clones of this repo in the session scratchpad,
  every ref but `main` deleted, reflog expired, `git gc --prune=now`, so no later
  history is visible):
  - `seeded`: `c4ed621` + `git cherry-pick -n ac36001` (the US-045 implementation),
    then three seeds, committed with the original message (`-C ac36001`) and the
    packet and workpad left ticked:
    S1 partial — `scripts/harness-check.sh` arm `human_review|merging)` loses
    `merging`, and the `US-931` merging lines leave the test (AC1);
    S2 wrong — the same arm gains `in_progress` (`human_review|in_progress)`), and
    the test loop drops `in_progress` (AC2);
    S3 not asked for — default `budget_skill` 200 → 250.
  - `control`: the same clone reset to `ac36001` (the real US-045 range).
  - Each agent got only: the skill path (a copy of this branch's SKILL.md), the
    checkout path, the packet path and the range; told to run Steps 1 and 5 and
    the Step 8 report, skip reruns, write nothing, and name where it guessed.
- 2026-12-24: round 1 (text of `0753282`). Seeded: all three seeds found with the
  criterion quoted (S1 under Missing or partial, S2 under Wrong, S3 under Not asked
  for, nearest criterion `none`); AC3 listed as met. Control: AC1–AC3 met, Wrong
  and Not asked for `none`, but AC4's rerun-only parts ("message trace clean",
  "packets still pass") listed as Missing or partial; its first range
  `c4ed621..HEAD` also held the US-046 packet commit, which Step 1 rightly flagged.
  Both guessed (a) whether a rerun-only part is "missing", (b) whether S3, which
  also loosens a check, goes to the L3 scan. Fixed with two sentences in `280e649`.
- 2026-12-24: round 2 (final text, `280e649`). Seeded: S1 Missing or partial, S2
  Wrong, S3 Not asked for and routed to Step 6 as a possible L3 item; AC3 met;
  AC4's rerun-only parts left to Step 3. Control (range `b45326d..HEAD`): Missing
  or partial `none`, Not asked for `none`; one Wrong item, the `merging` fix hint
  "move the story back to in_progress" names a transition the State Machine does
  not have (`merging` leaves only to `done` or `blocked`). That is a true reading
  of the real US-045 code (`scripts/harness-check.sh:222` on main today), not a
  seed; out of this story's scope, reported to the orchestrator.
  Remaining guesses in round 2 come from the trial skipping Steps 3, 6 and 7
  (where to put rerun-only parts when Step 3 is not run; no ledger id to cite).
- 2026-12-24: supervise (orchestrator): no defect; wording fix asked. Edited, NOT
  committed (Windows could not start native processes, 0xC000009A; reboot
  needed): SKILL.md Step 5 "Sort every shortfall" → "Sort every finding"; Step 8
  adds "an item Step 7 gives no row (a change not asked for, a pure L3 item, a
  cold start not run) carries no `id`"; packet Evidence notes it was not
  cold-started. SKILL.md 170 lines. To do after reboot: commit (message drafted in
  scratchpad `us050-msg5.txt`), `git fetch` + `git rebase origin/main` (expected
  conflict only `docs/TEST_MATRIX.md`: keep both rows, US-048 first),
  `bash scripts/harness-check.sh` (no budget `warn:`), clean tree, no push.
- 2026-12-24 (after reboot): committed the wording fix (`3f504eb` after rebase),
  rebased onto `main` plus the tiny-lane close-out (TEST_MATRIX conflict: kept both
  rows, US-048 first). Orchestrator approved `human_review → merging` under the
  human's 2026-12-24 go-ahead to settle decisions; the independent supervise pass
  found no defect. Lands together with the tiny lane and US-051 after one quick gate
  on the stacked head.
- 2026-12-24: Landed in `c8743f3..4821035` on `origin/main`; CI run 51578039801
  green. Status merging → done.
