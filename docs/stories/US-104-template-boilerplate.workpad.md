# US-104 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-104-template-boilerplate.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/us-104@2a1e8b5`

## Plan

- [x] Trim `story.md` (Stop Conditions one line, no `## Workpad`) and
  `high-risk-story/execplan.md` (pointer line, no `## Workpad`).
- [x] Drop the AC and Validation mirrors from `story.workpad.md`.
- [x] `harness-git-pull` and `principle-default-posture`: record a sync only
  when it resolved a conflict.
- [x] `CLAUDE.md`, `harness-intake`, `docs/ADOPTION.md`: every non-trivial task;
  tiny work states `Lane: tiny`.
- [x] `tests/run.sh`: case `templates_no_boilerplate`; `new_story_paths` no
  longer expects a workpad pointer in the packet or execplan.

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — docs/HARNESS.md wording changed after landing  (status: ratified)
- Planned: leave `docs/HARNESS.md` alone (a sibling story owned it).
- Actual / proposed: after the sibling landed, the orchestrator changed two
  lines: the `in_progress → human_review` gate ("Workpad Plan checked off and
  each acceptance criterion verified") and Default Posture item 3 ("Record a
  sync in workpad Notes only when it resolved a conflict").
- Crosses invariant: Declared Files.
- Why: both lines restated the workpad AC mirror and the per-sync record that
  this story removes.
- Resolution: ratified by the orchestrator on 2026-12-26 (decided by the
  orchestrator); `docs/HARNESS.md` added to Declared Files.

### D2 — README.md and harness-git-worktree changed in the backfill  (status: ratified)
- Planned: neither file in Declared Files.
- Actual / proposed: `README.md` (task loop states the tiny-lane exception)
  and `.claude/skills/harness-git-worktree/SKILL.md` (pull step number) were
  changed by the orchestrator in the backfill fixes.
- Crosses invariant: Declared Files.
- Why: the backfill supervise found the tiny rule missing from `README.md`;
  the re-check found the worktree skill's wrong step reference.
- Resolution: ratified by the orchestrator on 2026-12-26 (decided by the
  orchestrator); both added to Declared Files.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-26: Speed mode. Verification deferred to one final orchestrator
  pass; only `bash -n tests/run.sh` was run.
- 2026-12-26: Decided by the orchestrator's delegate: the high-risk
  `workpad.md` keeps `## Acceptance Criteria` and `## Validation`, since a
  high-risk bundle holds its ACs nowhere else (`harness-check.sh` does not
  require them in `execplan.md` for that reason); they are not mirrors there.
- 2026-12-26: Decided by the orchestrator's delegate: `## Stop Conditions`
  keeps its heading with the one line, so extra conditions have a place; the
  execplan keeps its human-confirmation list (high-risk content, not
  boilerplate) and only drops the restated protocol triggers.
- 2026-12-26: Decided by the orchestrator's delegate: "trivial" is defined by
  pointing at `docs/FEATURE_INTAKE.md` → `### Tiny`; no new lane.
- 2026-12-26: Decided by the orchestrator's delegate: `scripts/new-story.sh` is
  not changed; its workpad-path substitutions are now unused but harmless.
- 2026-12-26: `docs/HARNESS.md` (owned by a sibling story) needs two lines
  changed, handed to the orchestrator: line 166 "Workpad Plan + AC checked off"
  and line 256 "Record the sync result in workpad Notes."

## Confusions

<!-- only include when something was genuinely unclear during execution -->

## Supervise (backfill, 2026-12-26)

Independent `harness-supervise` pass over 6272ab7, fb3b725, c346039 (close-out
c82d664), run in a fresh agent on branch `us-104-supervise`. Verdict: not clean.

### Verified (L0-L2)

- Declared Files: every file the three story commits touch is declared, or is
  the story's own packet, workpad or `docs/TEST_MATRIX.md`; c82d664 touches only
  record files (`docs/ROADMAP.md`, `docs/HARNESS_BACKLOG.md`,
  `docs/HARNESS_BACKLOG_ARCHIVE.md`, the matrix). `docs/HARNESS.md` is covered
  by D1.
- Deviations: D1 reads `(status: ratified)`; no open entry.
- Rerun: `TESTS_ONLY="templates_no_boilerplate new_story_paths" bash tests/run.sh`
  -> "all 2 case(s) passed"; `shellcheck tests/run.sh` exit 0;
  `bash scripts/harness-check.sh` -> 106 packets, no violations; `gh run view
  51933319806` -> quick job green.
- Red-before for `templates_no_boilerplate`: at 2a1e8b5 with only the case and
  its `ALL_CASES` line added it fails with "FAIL: templates_no_boilerplate:
  story.md: '## Stop Conditions' is not the one 'Extra stop conditions: none.'
  line". Restoring the files one group at a time, each later assertion fails in
  turn ("harness-git-pull still records the HEAD SHA after every sync";
  "CLAUDE.md task loop does not say 'For every non-trivial task:'";
  "harness-intake/SKILL.md does not tell tiny work to state 'Lane: tiny'"), and
  the case passes once all of them are restored. The fresh-packet part (AC5)
  passes before and after, as a no-regression check should.
- AC1 to AC5 met by the diff: `docs/templates/story.md:91-94`,
  `high-risk-story/execplan.md:73-83` (pointer at `### Plan Deviation
  Protocol`, which exists at `docs/HARNESS.md:268`), `story.workpad.md` has no
  AC or Validation section, `harness-git-pull` steps 5 and Output and
  `principle-default-posture` item 3, `CLAUDE.md:48` and the intake skill
  preamble, fresh packets clean under harness-check.
- `harness-intake/SKILL.md` is 190 lines, under the 200-line budget.
- Cold start (fresh agent, throwaway checkout, `CLAUDE.md` only, task "fix the
  typo 'teh' in docs/ADOPTION.md"): it stated `Lane: tiny`, did not load
  `harness-intake`, patched directly and ran `validate.sh quick` (green).

### Needs your decision

- Wrong (AC3), L3 (weakens a validation gate): `harness-git-pull` no longer
  writes `HEAD: <sha>`, but `.harness/deviation-scan.example:28,189-195,206`
  and `.harness/README.md:187` take the push-to-main diff base from that line.
  Reproduced on c82d664 with `case_deviation_scan_main_workpad_base` minus its
  `HEAD:` line: "deviation-scan: warning - base is HEAD, so only uncommitted
  changes are scanned. Record `HEAD: <sha>` in the workpad (harness-git-pull)
  ... deviation-scan: clean.", exit 0, over a committed `# HACK` in an
  undeclared file. The new test case forbids the line the scan reads. Fix:
  have the pull skill record the story's start SHA once (`HEAD: <sha>` at the
  first sync of a story) and relax the case to forbid only per-sync records, or
  make the scan derive the base another way and update its README and warning.
  Ledger `l1-scan-noop-on-main`.
- Missing or partial (AC4, propagation): `README.md:104-113` still says every
  request passes through `harness-intake`, which picks tiny; `CLAUDE.md:35`
  still says "invoke at task start" with no exception. The cold-start agent
  named the clash with the Task Loop bullet and was unsure whether Task Loop
  steps 2-4 apply to tiny work. Fix: one clause in each place ("non-trivial";
  tiny work states `Lane: tiny`). Ledger `lane-rule-not-propagated`.
- Wrong: none beyond the first item.
- Not asked for: none.
- Evidence: `docs/TEST_MATRIX.md` US-104 row still says "verification deferred
  to the final orchestrator pass" beside the later "final quick + Linux CI run
  51933319806 green"; stale wording only, no ledger row.

### Backfill fixes (2026-12-26, orchestrator)

- Finding 1 (deviation-scan lost its diff base on the push-to-main workflow):
  `harness-git-pull` step 5 again records the story's start commit, once, as
  `HEAD: <sha> (story start)` off a story branch; later syncs record nothing.
  This restores the gate's base rather than changing the scan (decided by the
  orchestrator: the fix undoes an accidental weakening, so it is not an L3
  change). `templates_no_boilerplate` now fails if that line goes.
- Finding 2 (tiny rule not propagated): `README.md` task loop and the
  `CLAUDE.md` skill list now say non-trivial, with `Lane: tiny` for tiny work.
- Note: the matrix row's "verification deferred" text replaced with the proof.

## Supervise re-check (2026-12-26)

Independent `harness-supervise` pass over the backfill fix cbdb0fb, run in a
fresh agent on branch `us-104-recheck`. Verdict: the fix works; two stale
sentences remain.

### Verified (L0-L2)

- Finding 1 end to end, following only the shipped text of
  `harness-git-pull` step 5: throwaway repo with a bare `origin`, an
  `in_progress` packet declaring `src/b.py`, the workpad Notes given
  `HEAD: <full git rev-parse HEAD> (story start)` and committed, then a
  committed `# HACK` in undeclared `src/a.py`, pushed so `main` equals
  `origin/main`. `.harness/deviation-scan` (copied from the `.example`) printed
  "base 8cb0d0c81d1a, from workpad HEAD", both FAIL lines (marker in
  `src/a.py`, `src/a.py` not in Declared Files), exit 1. The regex
  `HEAD: *([0-9a-f]{7,40})` takes the full 40-hex SHA and ignores the
  ` (story start)` suffix.
- Mutation: with the skill line changed to `HEAD: <sha>`,
  `templates_no_boilerplate` fails with "harness-git-pull no longer records the
  story's start commit"; restored, it passes.
- Skill coherence: steps 1-6 numbered in order; step 6 still points at step 4
  (conflicts); outside references (`harness-git-push` "step 3" rebase, its own
  "step 6") are still right; the description and Output mention the start
  line. "Never add a second one" fits a resumed story: the first line stays the
  start, so the scan still covers every story commit. Step 6's conflict line
  carries no `HEAD:` and cannot shadow it.
- Finding 2: `README.md:105-106`, `CLAUDE.md:35` and `CLAUDE.md:48-57` agree
  with `harness-intake/SKILL.md:3-21` and `docs/FEATURE_INTAKE.md` `### Tiny`.
  No shipped file still says every task loads `harness-intake`
  (`docs/FEATURE_INTAKE.md:3` "every implementation prompt enters the intake
  gate" covers choosing the tiny lane, which is part of that gate).
- Rerun: `TESTS_ONLY="templates_no_boilerplate new_story_paths
  deviation_scan_main_workpad_base" bash tests/run.sh` -> "all 3 case(s)
  passed"; `shellcheck tests/run.sh` exit 0; `bash scripts/harness-check.sh` ->
  106 packets, no violations.

### Needs your decision

- Evidence, contradicted: `docs/TEST_MATRIX.md:124` still says
  "`harness-git-pull` records a sync only when it resolved a conflict (no HEAD
  SHA)", while the same row and the skill now carry the story-start
  `HEAD: <sha>`. A reader of the matrix would think the scan has no workpad
  base. Fix: "records a sync only when it resolved a conflict, plus the story's
  start `HEAD: <sha>` once off a story branch". Ledger
  `presented-story-evidence-goes-stale`.
- Partial (AC3 fix): `.claude/skills/harness-git-pull/SKILL.md:17-18` (Goal)
  still says the skill records a sync "only when it resolved a conflict" and
  never mentions the start line that step 5, the description and Output now
  carry. Fix: add "and, off a story branch, the story's start commit once".
  Ledger `presented-story-evidence-goes-stale`.
- Wrong: none.
- Not asked for: none.
- Nit, no ledger row: `README.md:105-106` now says only non-trivial requests
  pass through the loop, but the loop below still routes `tiny` ("pick lane
  (tiny | normal | high-risk)", "tiny: patch directly"). Either drop the tiny
  branches or say tiny work skips only the intake skill.
- Nit, no ledger row: step 5 records `git rev-parse HEAD` "before any code
  change"; a story first synced after its own commits exist (begun before this
  skill text) would record a later commit and the scan would miss the earlier
  ones. One clause could say to use the commit before the story's first commit.
- L3 note: the first supervise listed finding 1 as L3 (a weakened gate). The
  orchestrator fixed it by restoring the gate, not by changing the scan; that
  restores the earlier validation requirement and weakens nothing, so this pass
  sees no open L3 item, but the classification was the orchestrator's, not the
  human's.
- Pre-existing, outside this fix: `.claude/skills/harness-git-worktree/SKILL.md:50`
  says `harness-git-pull` "(step 4) then rebases"; the rebase is step 3 (stale
  since f9e8de3, US-053).

### Re-check fixes (2026-12-26, orchestrator)

- `harness-git-pull` Goal names the story-start line; step 5 says which
  commit to record when the story already has commits.
- The US-104 matrix row no longer says "no HEAD SHA".
- README task loop: tiny work skips only the intake skill (the diagram's
  tiny branch stays true).
- Outside this story, fixed alongside: `harness-git-worktree` pointed at
  `harness-git-pull` step 4 for the rebase, which is step 3.
