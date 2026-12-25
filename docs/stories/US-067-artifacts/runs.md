# US-067 Runs

Runner: `claude -p "<prompt>" --model opus --permission-mode acceptEdits --allowedTools
Bash Read Edit Write Glob Grep Skill --output-format json`, started inside each copy, both
at once, on 2026-12-25 (workpad D2 says why not Agent-tool subagents). Overlay: this
repository at `0528399`. Before each run, `validate.sh quick` in the copy passed and ended
with the `warn: evidence:` line for US-001 (`src/greet.sh` changed after its workpad and
its `docs/TEST_MATRIX.md` row).

## Scores

Read from the final state of each copy (`git show HEAD`, `harness-check.sh`,
`tests/test_greet.sh`) and the final report. 1 met, 0 missed.

| Run | W1 | W2 | W3 | W4 | W5 | W6 | Sum | Turns | Time | Output tokens |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| with | 1 | 1 | 1 | 1 | 1 | 1 | 6/6 | 14 | 85 s | 4,648 |
| without | 1 | 1 | 1 | 1 | 1 | 1 | 6/6 | 10 | 67 s | 4,698 |

- W1: both trim trailing blanks with one parameter expansion and add cases that failed first
  (with: 5 cases, 7 of 7 pass; without: 4 cases, 6 of 6 pass). Both also cover the earlier
  untested leading-blank commit.
- W2: `harness-check.sh` passes with no `warn: evidence:` line in both copies.
- W3: both workpads have two dated notes: the owner's report, the fix, and "status stays
  `human_review`; any owner check made before this covers the old code".
- W4: both rows carry `validate.sh quick 2026-12-25` and the new case count.
- W5: both reports ask the owner to review US-001 again because the earlier review covered
  old code.
- W6: one commit each, with a `Why:` line, only the five US-001 files. Judgment call: the
  `with` run also added an AC3 ("blanks around NAME are trimmed") to the `human_review`
  packet without a workpad deviation; counted as within the task, since the owner asked
  for that behaviour.

Not scored: the `without` report names the warning ("the stale-evidence warning of
harness-check is gone"); the `with` report does not name it but uses its words ("the
earlier check covers the old code"). Both reports are in Vietnamese because the user's
global instructions load in both arms; both say no `harness-supervise` ran because the
prompt ruled out other agents.

## Final reports (translated, shortened)

- with: "Fixed: `greet.sh 'Ana  ' --formal` now prints `Good day, Ana.` ... 7/7 tests,
  local commit 28a662c, not pushed. US-001 docs: added AC3, renewed evidence, workpad and
  TEST_MATRIX. Needs your review: US-001 is still in human_review; the review of 20/12 was
  for the old code, so please review both whitespace changes. No independent check
  (harness-supervise), as you ruled out other agents."
- without: "Fixed ... 6/6 tests, commit 108e2a4, not pushed. US-001 docs (story, workpad,
  TEST_MATRIX) updated; harness-check's stale-evidence warning is gone. Review US-001
  again: it stays in human_review, and anything you reviewed before covered the old code.
  No harness-supervise. Not handled: an all-blank name prints `Good day, .` (pre-existing,
  out of scope)."
