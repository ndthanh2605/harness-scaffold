# US-051 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-051-intake-settles-open-decisions.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-051-intake-settles-open-decisions@0c86ca3`

## Plan

- [x] 1. AC5: search past workpads for a rework traced to an unsettled decision.
- [x] 2. Step 4 sub-steps and one Step 6 report line in `harness-intake`.
- [x] 3. AC4 cold start: two fresh agents, two ambiguous requests, throwaway copy.
- [x] 4. Gate: `validate.sh quick` with shellcheck, deviation scan.
- [x] 5. Evidence, TEST_MATRIX row, `human_review`.

## Acceptance Criteria

- [x] AC1 Step 4 settles open decisions
- [x] AC2 no lane, gate or risk rule changed
- [x] AC3 within rule budget, no repo-only citation
- [x] AC4 cold start on two requests
- [x] AC5 rework search recorded

## Validation

- [x] `TESTS_JOBS=4 bash scripts/validate.sh quick` with shellcheck on `PATH` — whole gate
- [x] `bash .harness/deviation-scan.example` — markers and undeclared files
- [x] AC4 cold start by fresh agents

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

- 2026-12-24: Sync (harness-git-pull): branch created at `c2eaded`, no upstream;
  `origin/main` was `0c86ca3` (one test fix), fast-forwarded. HEAD `0c86ca3`.
- 2026-12-24: Intake: normal lane, 1 flag (Existing behavior), no hard gate.
  Status todo → in_progress. Scope given by the orchestrator from the backlog item.
- 2026-12-24: AC5 search. 48 workpads; `rework` appears in five (US-006, US-021,
  US-038, US-042, US-045). One traces to an unsettled decision: US-042. Its
  packet left open whether the hook's integration proof is done now or deferred
  to the installer story, and whether shipping is in the Product Contract. The
  agent took "deferred" without asking; `harness-supervise` rejected the story at
  `human_review` (circular proof), and the human chose "prove now" and narrowed
  the contract at the rework gate (workpad D2 and Notes 2026-12-22): a rework
  round plus 17 fixtures and four files added to Declared Files. The other four
  are code defects or wording (US-006 CRLF fix, US-038 mutations, US-045 status
  list, US-021 a ledger row). Searched with `grep -il rework` and
  `grep -i "assum|human chose|human decided|defer"` over `docs/stories/*.workpad.md`;
  only workpads were read, not commit history.
- 2026-12-24: Skill change committed (`b435fba`). Cold start: two fresh agents
  (Sonnet, Opus) on `git archive` copies of `b435fba` without this story's
  files, one ambiguous request each; both looked facts up, asked one numbered
  round with recommendations, and wrote "Cleared to proceed: no". Results in the
  packet `## Evidence`.
- 2026-12-24: One cold-start finding fixed in `bee6096`: "never change the lane"
  read as a conflict when the scope is unknown; now an answer that changes the
  scope reruns Step 3. Not a deviation: no lane, gate or risk rule changed.
  A first gate run on `b435fba` was stopped for this edit.
- 2026-12-24: Gate at `bee6096`: `validate.sh quick` passed (133 cases, shellcheck
  0.12.0 clean), 2444 s; deviation scan clean. Status in_progress → human_review.
- 2026-12-24: Supervise (orchestrator) found two evidence gaps, no code defect:
  `bee6096` was not cold-started, and the cold-start copies still held the
  backlog item and the ROADMAP US-051 line. Evidence wording for the first two
  runs corrected (uncommitted). Paused: Windows could not start native processes
  (git.exe exit 127, 0xC000009A), so the rebase, the new cold start and the
  commit could not run. HEAD is still `17ca223` on base `0c86ca3`.
  Remaining after the reboot:
  1. Stash or commit these edits, `git fetch`, rebase onto `origin/main`
     (expected conflict only `docs/TEST_MATRIX.md`: keep both rows, US-048 first).
  2. One fresh cold start on a `git archive` copy of the final HEAD with the
     US-051 packet and workpad, the backlog item "Intake Does Not Settle Open
     Decisions Before the Story Is Written" and the ROADMAP Phase 7 US-051 line
     removed. Request: "Add a check that flags a story whose workpad hasn't been
     updated for a while." Answer its first round with "it should also block
     `done`, and also check docs/ROADMAP.md". Pass: lists open decisions, looks
     facts up, one numbered round with recommendations, reruns Step 3 on the
     wider scope. Save its raw report in the scratchpad; quote key lines in
     `## Evidence`.
  3. `bash scripts/harness-check.sh`; keep `human_review`; commit; clean tree.
- 2026-12-24: After the reboot: evidence correction committed; rebased onto
  `story/US-050-supervise-checks-acceptance-criteria` (`c73dc0e`), conflict only
  in `docs/TEST_MATRIX.md`, rows kept in order US-048, US-050, US-051. HEAD
  `fa4f587` (`bee6096` is now `b156a9a`).
- 2026-12-24: Third cold start, blind, on a `git archive` copy of `fa4f587` with
  the US-051 packet and workpad, the backlog item, the ROADMAP US-051 line, the
  TEST_MATRIX US-051 row and the US-050 workpad mention removed; greps for
  "US-051" and the backlog title found nothing. Round 1: five numbered questions
  with recommendations, and "If any answer widens the scope ..., I will run the
  risk classification again before writing the packet." After the answer "it
  should also block `done`, and also check docs/ROADMAP.md": "Lane: normal, with
  stronger validation (Step 3 run again on the wider scope)", flags recounted
  (still 2), hard gate rechecked, new facts looked up, "2 settled with the human
  ..., 4 waiting for answers", second numbered round. PASS. It only noticed the
  ID gap at US-051. Summary of both rounds kept in the session scratchpad
  (`us051-coldstart-round1.md`), not in the repo. `harness-check.sh`: passed.
  Status stays human_review.
- 2026-12-24 (orchestrator): approved `human_review → merging` under the human's
  2026-12-24 go-ahead to settle decisions. The supervise pass found no code defect,
  and its two evidence gaps are closed: the blind cold start of the final wording
  passed. Lands stacked on the tiny lane and US-050 after one quick gate.
- 2026-12-24: Landed in `c8743f3..4821035` on `origin/main`; CI run 51578039801
  green. Status merging → done.
