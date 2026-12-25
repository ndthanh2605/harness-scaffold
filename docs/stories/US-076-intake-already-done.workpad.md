# US-076 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-076-intake-already-done.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-076-intake-already-done`

## Plan

- [x] 1. Add the already-done form to `harness-intake` Step 6 (4 lines, skill 194 lines).
- [x] 2. Packet, workpad, TEST_MATRIX row.
- [ ] 3. Fresh-agent replay and gates — deferred to the final pass.

## Acceptance Criteria

- [x] AC1 Step 6 names the slot, the open decision and the four field values
- [x] AC2 skill at 194 of 200 lines (`wc -l`)
- [ ] AC3 fresh-agent replay — deferred to the final pass

## Validation

- [ ] Not run in this pass: the orchestrator asked for speed mode (no tests, no
  shellcheck, no harness-check, no validate). Verification deferred to the final pass.

## Deviations

### D1 — worktree created directly, not by `story-worktree.sh start`  (status: ratified)
- Planned: create the story worktree with `scripts/story-worktree.sh start`.
- Actual / proposed: `git worktree add -b story/US-076-intake-already-done
  ../harness-scaffold.worktrees/US-076-intake-already-done main`.
- Crosses invariant: the worktree-creation step of the Task Loop.
- Why: the packet is not on origin before the work, so `story-worktree.sh start`
  refuses.
- Resolution: ratified by the orchestrator, 2026-12-25.

## Notes

- 2026-12-25: `todo → in_progress → human_review` in one pass; the skill lives at
  `.claude/skills/harness-intake/SKILL.md` (no `global-skills/harness-intake`).

## Confusions

<!-- only include when something was genuinely unclear during execution -->

- 2026-12-25: landed on main by the orchestrator; deferred verification ran in the final `validate.sh quick` pass; packet set to done.

## Backfill review (2026-12-25)

Independent post-landing review (`harness-supervise` rubric) of 0a6e14e, on main
091d101. Not the author's session.

- Declared Files: 0a6e14e touches `.claude/skills/harness-intake/SKILL.md`,
  `docs/TEST_MATRIX.md`, the packet and the workpad; all declared.
- Deviations: D1 is `ratified`.
- AC1: met. `.claude/skills/harness-intake/SKILL.md:126-129` names the slot (facts
  stand in for the proposal), the one open decision and the four field values.
- AC2: met. `wc -l .claude/skills/harness-intake/SKILL.md` → 194; the final
  `validate.sh quick` (CI run 51755017293 on 091d101, green) includes the skill budget.
- AC3 (deferred, now run): one fresh Sonnet agent on a detached worktree of main
  with the US-066/US-076 traces removed, given only "Add a --dry-run option to the
  installer." (read only, reply with the one message). It wrote **Lane:**
  `n/a — already done`, **Story:** `docs/stories/US-001-install-harness.md — status: done`,
  **Open decisions:** `1 waiting for answers`, **Cleared to proceed:** `no — ...`;
  facts first (flag, help text, owner story, tests, docs), one numbered question
  (recommended answer: change nothing), report last; changed no file. **Pass** on all
  three US-066 guesses. Prompt, setup, verbatim reply and score:
  `docs/stories/US-076-artifacts/replay.md`.

Findings:

- F1 should-fix — `docs/stories/US-076-intake-already-done.md:109` still reads
  "AC3: not run", and `docs/TEST_MATRIX.md:96` has no AC3 evidence. Scenario: a
  reader of the packet or the matrix believes the E2E proof the Validation table
  promises was never made. Fix: cite `docs/stories/US-076-artifacts/replay.md` in both.
  Recommendation: fix now (one line each, docs only).
- F2 nit — `.claude/skills/harness-intake/SKILL.md:126-129` names four fields for the
  already-done path but not **Risk flags**, **Hard gate** or **Relevant principles**;
  the template (`:135-141`) keys principles off the lane, which is now `n/a`. The
  replay agent filled them as `0 — none`, `no` and "none (no implementation)" by its
  own choice. Scenario: a second agent lists the normal-lane principles or rates risk
  flags for a change nobody will make, and the reports drift. Also `:135` still lists
  only `<tiny | normal | high-risk>`, so `n/a — already done` is outside the template's
  own value set. Recommendation: backlog (one clause, "the other fields read none/no";
  the skill has 6 lines of budget left).
- F3 nit — one run only (as US-066). Recommendation: accept.

### Decisions

- F1 — decided by the orchestrator: fix now; the packet's AC3 line and the matrix row cite `docs/stories/US-076-artifacts/replay.md`.
- F2 — decided by the orchestrator: backlog ("harness-intake Leaves Some Fields Open on the Already-Done Path").
