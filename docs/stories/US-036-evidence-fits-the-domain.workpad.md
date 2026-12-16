# US-036 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-036-evidence-fits-the-domain.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-036-evidence-fits-the-domain@b77b517`

## Plan

- [x] 1. Installer cases expect `docs/EVIDENCE.md`; seen red first.
- [x] 2. Write `docs/EVIDENCE.md`; add it to the manifest and `docs/README.md`.
- [x] 3. One line in the normal and the high-risk template.
- [x] 4. Extend Steps 4, 6 and 7 of `harness-supervise`.
- [x] 5. Apply the new step to E02 US-023 and E07 US-008 of DienChan.
- [x] 6. Installer runs and gate on Git Bash and WSL.
- [x] 7. AC7 repeated by a fresh agent, arranged by the main session.
- [x] 8. Independent review (`harness-supervise`).

## Acceptance Criteria

- [x] AC1 seven kinds: proof, what only looks like it, who produces it
- [x] AC2 rules for every kind
- [x] AC3 short, no required tool
- [x] AC4 template lines
- [x] AC5 supervise step and cold start
- [x] AC6 shipped on install and `--update`
- [x] AC7 the author's run and two fresh agents' runs separate the two stories

## Validation

- [x] `bash scripts/validate.sh quick` on Git Bash, shellcheck on `PATH`, empty
  `GIT_CONFIG_GLOBAL` — whole gate
- [x] the same in a WSL Debian clone — whole suite, no shellcheck there
- [x] scratch `inst.sh` on both systems — install into an empty folder, and
  `--update` over an install of `96c2ae7`
- [x] AC7 by a fresh agent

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

- 2026-12-16: The packet was approved by the main session under authority the user
  delegated, not by the user directly. todo → in_progress. HEAD: b77b517
- 2026-12-16: **Red first.** `install_fresh_and_idempotent` and
  `install_update_keeps_seeds` failed because `docs/EVIDENCE.md` was not installed.
  Both were extended; no new case. `harness-check.sh` compares the manifest with
  skill files only, so nothing else notices a missing `docs/` file.
- 2026-12-16: **Design.** The reference is at `docs/EVIDENCE.md`, the declared path.
  It has 46 lines and about 780 words. It has one rule beyond AC2, "One miss
  counts for all", because of what E02 US-023 shows (next note). The definition of
  a cold start is only there; the skill links to it.
- 2026-12-16: **Correction to the packet's Design Notes.** They say the positions of
  E02 US-023 were checked with the tables that produced them. That holds for the
  closing script (`check-point-position-labels-data.mjs` is built from the
  `phase2-*.md` tables), but not for the whole story. Two fresh agents also
  measured 90 records with their own calibration and found 32 more than 20 px off. The
  front report (`phase2-reverify-front.md`, Root causes 1) says the whole column table of band FA
  is shifted by one column. The story closed with 5 of those FA records (379, 302,
  124, 423, 399) unchanged and the band not measured again. US-026 then corrected 169
  records, 63 of them among the 64 of band FA (computed from git, `421f1e8`,
  `a6bb449^`, `2ee5c93`). The backlog item is reworded; the packet is not.
- 2026-12-16: **AC7, E02 US-023: poor evidence.** Read-only, DienChan at `8cf9e2f`,
  nothing rerun. Needs your decision:
  - Data: missing a comparison with the source by a second method for all records.
    The packet says `pos` was "independently verified correct" for the 91 flagged
    records, but the script it cites reads the producer's tables, and "re-verified
    against live data" compares the file with the change report.
  - Data: the second method that was used covers 90 of 447 records and contradicts
    the claim (rule 5). Its shifted-table finding is in the workpad only as an
    "artifact on 210".
  - UI: missing a comparison with the expected look. The random sample of
    screenshots was judged "inside/near the face", not against the chart.
  - Kept: the script is in no rung, and it exits 0 with records flagged.
- 2026-12-16: **AC7, E07 US-008: fitting evidence**, with two smaller gaps. Same
  conditions. Verified: the built package was installed on a named phone, with
  versionCode 9 read back and 171 files in the package equal to the staged ones; the
  changed screens were driven there; digests of the stored data are equal before and
  after the update, read in a new process. The digests exposed a stray key during the
  work, and the `lessons` step failed once. What was not exercised is named. Needs your decision:
  - `cold start not run`: `canon.md`, `lessons.md` and `progress.md` are new feature
    files and `drive.mjs` changed. No cold start is recorded, and one would touch
    the owner's phone.
  - Shown to fail: no failing run is recorded for the `canon` step.
- 2026-12-16: **Limits of this AC7 run.** The author ran it, knew the outcome of both
  stories, and wrote the reference with them in view. It shows that the step can be
  applied, not that a fresh reader gets the same result. Plan step 7 is for that.
- 2026-12-16: **Installer**, at `3bd47b3`, same numbers on Git Bash and WSL Debian.
  Empty folder: 54 created, the reference identical to the source. `--update` over an
  install of `96c2ae7`: 1 created (the reference), 4 updated (supervise, both
  templates, `docs/README.md`) with backups, 49 skipped, a project line in
  `docs/TEST_MATRIX.md` kept. `validate.sh quick` passes in every target.
- 2026-12-16: **Gate** at `3bd47b3`. Git Bash with shellcheck: 88 cases passed,
  `=== validate:quick passed ===`, 6 minutes. WSL Debian
  clone: 86 cases passed, 2 not applicable, `passed with 1 skipped check(s)` (no
  shellcheck there). Linux CI waits for the push.
- 2026-12-16: Not changed, because not declared: the folder tree in the root
  `README.md` does not list `docs/EVIDENCE.md`.
- 2026-12-16: **AC7 by a fresh agent**, at `c391b70`. It got only the rules and each
  repository as it was when its story closed, and was not told which story was
  poor. E02 US-023: the evidence does not support the main claim (band FA one column
  off, 14 known mismatches left, a summary that contradicts its report). E07 US-008: it
  does. Every rerun of US-023 passes, so a rerun alone would have cleared it.
- 2026-12-16: **Independent review** of `b77b517..c391b70`: ready to land, nothing
  blocking; gate, both installers and the red tests repeated. Changed by the main
  session from the two reports: missing proof counts only when the claim rests on it;
  a form for evidence that contradicts the claim, reported first; rules 2 and 3
  no longer ask for a failing run of a one-time check or for a rung the repo does
  not have; proof must be newer than the change; a narrower cold-start trigger;
  migrations named in the data row.
- 2026-12-16: **AC7 and planning on the final wording**, by a second fresh agent on a
  smaller model: same verdicts on both stories (US-023 "contradicted by" its own
  report), and a Validation table for an invented story with a device row it would
  not have written otherwise. After that run one phrase changed: a migration is
  one "of data users already have", because the agent asked for a rollback of a file
  in git. `README.md` was added to the declared files for its folder tree.
- 2026-12-16: Approved under delegation by the main session, not by the user directly.
  in_progress → human_review → merging.
- 2026-12-16: Pushed `b77b517..346c8ba`, Linux CI run 49743306976 green. merging → done.

## Confusions

None.
