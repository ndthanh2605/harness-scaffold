# US-097 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in
     overview.md, design.md, execplan.md and validation.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-097@8b8d306`

## Plan

- [x] 1 Worktree on branch `US-097-narrow-autonomous-lane` (orchestrator's name), bundle via `new-story.sh --high-risk`
- [x] 2 Phase 5 precondition recheck (Notes)
- [x] 3 `docs/FEATURE_INTAKE.md` (Lanes: Auto; Intake Flow; Classification), `docs/HARNESS.md` (State Machine row, **Auto lane**)
- [x] 4 Skills: `harness-intake`, `harness-supervise`, `harness-gardener`, `harness-git-push` (PR body line), `harness-git-pull` (step 3 PR-mode clause)
- [x] 5 `docs/ADOPTION.md` (Optional: Auto Lane), `docs/GLOSSARY.md`, `docs/TEST_MATRIX.md`
- [ ] 6 Verification (orchestrator's final pass)

## Acceptance Criteria

- [ ] AC1 Auto lane in Lanes and intake (diff review)
- [ ] AC2 State Machine end checks, endings, drop rule (diff review)
- [ ] AC3 gardener diff sweep per auto range, non-nit drops (diff review)
- [ ] AC4 off unless `.harness/auto-lane` holds `on` (diff review)
- [ ] AC5 harness-git-pull PR-mode clause (diff review)
- [ ] AC6 no story number in shipped files (`validate.sh quick`, final pass)

## Validation

- [ ] `bash scripts/validate.sh quick`

SPEED MODE: no test, lint or validation run in this session; verification is
deferred to one final orchestrator pass.

## Deviations

### D1 — final-pass fix outside Declared Files  (status: ratified)
- Planned: the story changes only its Declared Files.
- Actual / proposed: the Phase 21 final pass fix a984fcc changed `scripts/harness-doctor.sh` (and `tests/run.sh`, a case of US-095) to make `scripts/harness-doctor.sh` skip the opt-in file this story's skills name.
- Crosses invariant: Declared Files.
- Why: harness-doctor reported the opt-in file as a missing managed file on every install; 4 of 186 quick cases failed.
- Resolution: ratified by the orchestrator on 2026-12-26 under the user's go-ahead to settle decisions, recorded in the Phase 21 backfill (it was disclosed only in Evidence before).

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-26: L3 approved by the human (backlog item "Narrow Autonomous Lane").
  Decisions below were made by the orchestrator, or by this agent where the
  orchestrator left them open, under the user's go-ahead to decide open
  choices without asking.
- Phase 5 inner-loop precondition recheck (`docs/ROADMAP.md` → Phase 5: over the
  last five done stories, no reverted commit; supervise found no undeclared file
  or unratified deviation; the latest gardener sweep promoted no new weed). The
  last five packets with status `done` are US-089..US-093 (US-094, US-095,
  US-096 are still `in_progress`, landed in speed mode). Result: **does not hold
  as written** (not confirmable):
  - No reverted commit: holds (`git log --oneline | grep -i revert` is empty).
  - Deviations: holds; US-089..US-093 record none (US-093 "None."; the others
    carry only the template placeholder).
  - Supervise: no independent `harness-supervise` pass is recorded for
    US-089..US-093 (Phases 19 and 20 closed after a Git Bash quick pass only),
    so "no undeclared file" is unverified.
  - Latest gardener sweep: the last sweep is `04aa608..4093cca` (`d33fcf1`),
    older than all five stories, and it did file a promotion
    (`story-id-shape-duplicated`, promoted-L1 by US-095); no sweep covers
    US-085 onward.
  Open item for the orchestrator: run `harness-supervise` over US-089..US-093
  (or a gardener sweep from `4093cca`) before any repository opts in, or decide
  that the precondition is met. Implemented anyway, as instructed.
- Decision (orchestrator): the backfill review is replaced by a
  `harness-gardener diff <main branch>` sweep over every auto-lane story's
  range, recorded in the workpad before `human_review → merging`; any finding
  that is not a nit drops the story out of the auto lane back to
  `human_review`.
- Decision (orchestrator): a repository opts in explicitly; default off for
  every existing consumer. Agent's choice of form: the one-line file
  `.harness/auto-lane` holding `on` (absent or anything else is off). Smallest
  form, mirrors `.harness/git-mode`, cannot be rewritten by the installer's
  managed `CLAUDE.md` block, and an agent cannot misread it. Only a human
  writes it; no script reads it (absent and unknown are both the safe side, so
  there is nothing to fail closed on), so no case and no manifest change.
- Decision (agent): auto is a variant of the normal lane, not a fifth packet
  shape. Tiny already lands without review; high-risk is never auto. The packet
  must already exist (intake Step 4 still asks the human before creating one),
  so an unattended run works from an accepted `todo` packet.
- Decision (agent): a story that changes anything under `.harness/` or in
  `CLAUDE.md` is never auto, so an auto story cannot loosen its own gates or
  the switch.
- Decision (agent): any recorded deviation ends the auto lane, since ratifying
  it is a human's call.
- Decision (agent): "clean supervise" = "Needs your decision" reads `none` and
  the report does not start `Not independent`; harness-supervise writes the
  same report for every lane.
- Decision (agent): a nit is wording, layout or a name with no effect on
  behaviour or proof. Nits are recorded, not fixed (a fix would change the
  range after supervise). The gardener's ledger rows for the range go in the
  story's next commit; `Last sweep` does not move for a story-range diff.
- Decision (agent): PR mode in the auto lane: the close-out commit carries the
  records, the PR body carries the supervise and gardener reports, and the
  agent never merges, approves or turns on auto-merge (US-096 invariant).
  Whether the host merges without a review is its branch-protection setting.
- Decision (agent): a story that drops out records `Auto lane: dropped —
  <check>` and stays in the normal lane, also after rework.
- Follow-up from US-096 (assigned by the orchestrator): `harness-git-pull` step
  3 now says that in PR mode a pushed story branch (or one with an open pull
  request) takes the default branch in by merge, never rebase, matching
  `harness-git-push` → PR Mode step 6.
- `scripts/harness-check.sh` has no lane allowlist (the lane is not a packet
  field), so no script or case changed.

## Backfill review (2026-12-26)

Independent supervise (fresh subagent, read-only): Declared Files match 7f10182; a984fcc touched files outside them (now D1, ratified). AC1-AC6 met in text. Defects fixed in US-099: harness-git-push still required a human approval before an ff push; the self-protection list missed the gate scripts, skills and CI; the gardener check could be self-graded; deviation-scan `skip` read as a pass; the lane was not persisted in the workpad; the records commit order was unstated; ADOPTION's PR-mode merge wording; glossary restated the lane. Phase 5 precondition (gardener sweep 4093cca..6ec8146 over US-093..US-097): no reverted commit holds; no undeclared file fails (a984fcc, now ratified) and no supervise pass was recorded before this backfill; the sweep moves two existing rows to `proposed`. Verdict: not met on 2026-12-26; this repository is not opted in.
