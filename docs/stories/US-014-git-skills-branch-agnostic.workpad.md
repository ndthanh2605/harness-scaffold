# US-014 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-014.md. -->

**Environment:** `local:F:/Projects/harness-scaffold@533e6dc`

## Plan

- [x] 1. Rewrite harness-git-commit (Next step, 🤖 line, deviation-scan pointer)
- [x] 2. Rewrite harness-git-push (gate, upstream/default range, push-all note, tiny lane)
- [x] 3. Rewrite harness-git-pull (ff-only on default, upstream + origin/HEAD on branches, tiny lane)
- [x] 4. README skill list, backlog (worktree evidence, commit-lint/secret-scan item), TEST_MATRIX, ROADMAP
- [x] 5. Validate (greps, quick, fresh install, temp-clone walk), supervise, human_review

## Acceptance Criteria

- [x] AC1
- [x] AC2
- [x] AC3
- [x] AC4
- [x] AC5
- [x] AC6
- [x] AC7
- [x] AC8

## Validation

- [x] `bash scripts/validate.sh quick` — green (2026-12-08)
- [x] AC1/AC2/AC5 greps over the three skills: `main` only as an example or
  comment; no `Co-Authored-By` template line (one prose mention that it is
  not required); 5 `🤖` occurrences (counted by Python; Git Bash grep miscounts
  the emoji under its locale); no "update the PR", "merged PRs", "story
  branch", or "no mechanical gate".
- [x] AC7: secret-pattern lines of commit and push diffed against `HEAD`:
  identical.
- [x] AC1/AC3 dry walk in a temp bare origin + clone: on never-pushed
  `feat/x`, push step 3 resolves `BASE=origin/main` and lists `feat: b`;
  after `git push -u`, `BASE=origin/feat/x`; pull step 1 resolves
  `DEFAULT=origin/main`; `git pull --ff-only` → "Already up to date".
- [x] AC8: fresh `install-harness.sh -y` into an empty repo: the 3 skills are
  byte-identical to source; `harness-check` green there.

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

- YYYY-MM-DD: <progress note>

## Confusions

<!-- only include when something was genuinely unclear during execution -->

- 2026-12-08: Synced with origin/main. Result: clean (already up to date). HEAD: 533e6dc
- 2026-12-08: todo → in_progress. Lane A of a split intake; lane B (commit-lint.sh + secret-scan.sh, high-risk: audit/security) awaits human acknowledgement.
- 2026-12-08: Self-caught while writing push step 2: `[ -x hook ] && bash hook` exits 1 when the hook is absent, which the step itself treats as a failed gate (ledger `silent-exit-under-pipefail` class). Replaced with an `if` body before commit.
- 2026-12-08: harness-supervise (fresh agent, no shared context) reran every claim on `533e6dc..c2f80d3`: all green, 9/9 declared files, no deviations, no L3. Four findings, all fixed in skill text with the secret patterns unchanged (re-diffed against `533e6dc`):
  1. Push step 3 failed open: with no upstream and no `origin/HEAD`, `BASE` was empty and the step 4 scan checked nothing. This regression came from US-014, because the old text used `origin/main..HEAD`. Fix: print `BASE` and stop when it is empty. Re-proved: a fresh clone of an empty bare origin gives `BASE=[]`.
  2. Push step 4: grep exits 1 in the passing case. Fix: the text now says that no output means pass.
  3. Pull step 3: the code block held both `merge` and `rebase` as runnable lines. Fix: rebase moved to prose.
  4. Pull step 2 on a never-pushed branch: exited non-zero. Fix: the step is wrapped in an `@{u}` guard. Re-proved: rc 0.
