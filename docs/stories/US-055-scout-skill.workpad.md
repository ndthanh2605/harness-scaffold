# US-055 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-055-scout-skill.md. -->

**Environment:** `win10:F:/Projects/harness-scaffold.worktrees/US-055-scout-skill@c8743f3`

## Plan

- [x] 1 Write `.claude/skills/harness-scout/SKILL.md` (AC1, AC2)
- [x] 2 Add it to the main manifest and to the fresh-install case in `tests/run.sh` (AC3)
- [x] 3 Two no-hook `claude -p` runs in a DienChan clone, graded (AC4)
- [x] 4 README, CLAUDE.md, ADOPTION, ROADMAP, backlog archive, TEST_MATRIX (AC5)
- [x] 5 `validate.sh quick`, then `harness-supervise`, then human_review

## Acceptance Criteria

- [x] AC1 skill with frontmatter, dispatch rule, subagent prompt, answer form
- [x] AC2 fallback when no `scout-enrich` block appears
- [x] AC3 in the main manifest; fresh install checks it; harness-check green
- [x] AC4 two no-hook runs, both right
- [x] AC5 docs updated

## Validation

- [x] `bash scripts/validate.sh quick` — the harness gate, including the fresh-install case
- [x] AC4 runs — the skill works without the hook

## Deviations

### D1 — AC5's ROADMAP tick lands in the `done` commit  (status: ratified)
- Planned: AC5 lists "`docs/ROADMAP.md` 6e is ticked" among the docs done before review.
- Actual / proposed: 6e stays `[ ]` with an "in review" note until the `done` commit,
  which ticks it.
- Crosses invariant: the AC5 proof method (unmarked, so an invariant by default).
- Why: `scripts/harness-check.sh`'s closure-claim rule fails an `[x]` that names a
  story not yet `done`; the gate cannot be green with the tick before then.
- Resolution: ratified by the human at human_review on 2026-12-24 ("duyet").

## Notes

- 2026-12-24: worktree created by `story-worktree.sh start US-055` from origin/main
  `c8743f3` (the packet commit); the branch is level with origin/main, so the
  `harness-git-pull` sync is a no-op. Status `todo → in_progress`.
- 2026-12-24: the human approved the packet and the two no-hook runs ("duyet").
- US-049 (another session) adds skill frontmatter checks; the new skill carries
  `name` and `description` so it should pass them. Rebase before the push.
- 2026-12-24: skill, manifest line and fresh-install check committed in `de3a952`.
  Mutant: with the manifest line removed, `TESTS_ONLY=install_fresh_and_idempotent`
  fails with the new message; restored, it passes.
- 2026-12-24: AC4 in a clone of DienChan `bbd8b41` installed without `--with-scout`
  (no `.claude/settings.json`, so no hook). Q2 and Q4: both right (7/7, 6/6); every
  read a 12–42 line window; 0.28 USD for both. `US-055-artifacts/results.md`.
  The answers were in Vietnamese once: user-level CLAUDE.md still loads under
  `--setting-sources project,local`, as US-048 noted; it does not touch the grade.
- 2026-12-24: ROADMAP 6e stays unticked until `done`: harness-check's closure-claim
  rule refuses an `[x]` that names an unfinished story. The backlog item is archived
  now (its status reads `done (US-055 ...)`, which the rule does not inspect); the
  "Also worth doing" `scripts/` manifest check became its own proposed item so it is
  not lost with the archive.
- 2026-12-24: `validate.sh quick` on `7ba5f50`: 133/133 passed. Evidence filled in.
- 2026-12-24: supervise (fresh context) on `599e86f`: Declared Files, Deviations,
  quick rerun (133/133), AC1–AC4 pass; AC4 regraded from the raw streams. It raised:
  no cold start of the skill (`docs/EVIDENCE.md`, new on main), the AC5 tick deferred
  without a Deviation (now D1), and a rebase. Proposed ledger rows
  `skill-cold-start-missing`, `ac-conflicts-closure-rule`.
- 2026-12-24: rebased onto origin/main `0151936` (US-049..051 landed); four docs
  conflicts, all keep-both. harness-check green with US-049's frontmatter checks.
- 2026-12-24: cold start in a story-free clone of this branch: right; two guesses led
  to two clarifying sentences in the skill. `US-055-artifacts/cold-start.md`.
- 2026-12-24: quick on rebased `b09b760` green; status `in_progress → human_review`.
- 2026-12-24: the human approved the review, ratified D1 and approved the merge and push ("duyet"). Status `human_review → merging`.
- 2026-12-24: two more rebases (US-052 landed meanwhile; keep-both docs conflicts); gate 139/139; pushed fd9f1e9..edce05d. Status `merging → done`; ROADMAP 6e ticked.
