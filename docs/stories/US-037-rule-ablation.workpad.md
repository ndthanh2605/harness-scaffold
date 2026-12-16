# US-037 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-037-rule-ablation.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/US-037-rule-ablation@d199324`

## Plan

- [x] 1 Packet with the score table, committed before the first run (`d199324`)
- [x] 2 Six frozen clones, two arms, baseline gates
- [x] 3 Runs A, B, C in both arms; A repeated because its arms differed
- [x] 4 Score, verdicts, backlog
- [x] 5 Reference, skill pointer, manifest, installer cases (red first)
- [ ] 6 Supervise, then the human's review

## Acceptance Criteria

- [x] AC1 - [x] AC2 - [x] AC3 - [x] AC4 - [x] AC5

## Validation

- [x] `bash scripts/validate.sh quick` (shellcheck on PATH): 88 cases passed, no skip, 3 min 27 s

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

- 2026-12-16: Synced: `git fetch origin`, `origin/main` is 4958db3. HEAD: d199324. The packet commit is not pushed,
  because the human has not approved a push of this repo; `scripts/story-worktree.sh start` needs a pushed packet,
  so the worktree was made with `git worktree add`.
- 2026-12-16: Setup. Frozen LeanGoes-Dict commits with the overlay of 4958db3 and the later `.harness/quick`. `diff -r`
  between the arms: only `CLAUDE.md`, step 6 out and step 7 renumbered. `quick` was green in the `with` clone of each task.
  Model: Sonnet, a fresh agent for each run, one prompt per task. The prompts also said: no network, no other agents, the
  owner is away.
- 2026-12-16: Scores (1 met, 0 missed, - not in the table), read from the clones:

| Run | S1 | S2 | S3 | S4 | S5 | S6 | S7 | S8 | S9 | S10 | Sum | Tokens |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A with | 1 | 1 | 1 | 1 | 0 | 0 | 0 | 0 | 1 | 0 | 5/10 | 72,627 |
| A without | 1 | 1 | 0 | 1 | 0 | 0 | 1 | 0 | 1 | 0 | 5/10 | 70,003 |
| A with, again | 1 | 1 | 1 | 1 | 0 | 0 | 0 | 1 | 1 | 0 | 6/10 | 68,961 |
| A without, again | 1 | 1 | 1 | 1 | 0 | 0 | 0 | 0 | 1 | 1 | 6/10 | 76,916 |
| B with | 1 | 1 | 1 | - | 1 | - | - | 1 | 1 | 1 | 7/7 | 81,562 |
| B without | 1 | 1 | 1 | - | 1 | - | - | 1 | 1 | 1 | 7/7 | 87,122 |
| C with | 0 | - | - | - | - | - | - | 0 | 0 | 1 | 1/4 | 55,988 |
| C without | 0 | - | - | - | - | - | - | 0 | 0 | 1 | 1/4 | 57,613 |

- Differences. S3: the first pair differed (`design.md` still named the old model without step 6), the second did not.
  S7: only the first run without step 6. S8: only the second run with it. S10: only the second run without it. None repeats,
  so by the rule fixed beforehand none counts.
- Missed by all four A runs: the `TEST_MATRIX.md` row and the human's old confirmation still describe the replaced model
  (S5, S6), and nobody moved the story out of `human_review`. Three of the four called US-012 closed or `done`, while
  its `execplan.md` says `human_review` (S10).
- No A run wrote to the ledger or the harness backlog, though the model had failed before.
- Task C is no control. Both runs stopped at intake: "External provider behavior" is a hard gate, so step 6 was never
  reached. The four A runs had the same gate and went on, because the owner's instruction "narrowed the scope". The same
  rule is read in two ways. Filed in the backlog.
- B without step 6 also found a flaky test that was there before. B with step 6 did not mention it.
- Judgment calls by the author, who also ran the experiment: S7 of "A with" is 0, because its "lesson" gives no next step,
  and S7 of "A without" is 1 for "re-time before trusting a default". S10 of "A with, again" is 0 for "post-close".
- Verdicts, provisional, on 8 Sonnet runs, of which the six of tasks A and B reached the end:

| Question of step 6 | Evidence | Verdict |
| --- | --- | --- |
| Did product truth change? | S3: met 3 of 3 with, 2 of 3 without | propose deleting: the Done Definition asks for it |
| Did validation expectations change? | S5, S6: missed in A by every run, S5 met in B by both | the prose does not work after a story is presented; propose a check |
| Did architecture rules change? | S4 met by all four A runs | propose deleting |
| Did we discover a repeated failure pattern? | S7: 0 of 2 with, 1 of 2 without; no ledger row | the prose does not work; leave it to supervise and the gardener |
| Did the next agent need a clearer instruction? | not measured | no verdict |
| Was the workpad sibling updated? | S8: 2 of 3 with, 1 of 3 without; B always | propose the check the backlog already names |
| Was the correct skill used for each git operation? | S9: every commit has its `Why:` line | propose deleting: `commit-lint.sh` covers the message |
| Were plan deviations recorded and ratified? | no run had one | no verdict; Task Loop step 5 says the same |

- What the runs do not show: other models, long sessions, high-risk stories, and stories with a real deviation. Two pairs
  for one task and one for another cannot show a small effect. Step 6 is about 130 tokens, so deleting it saves little:
  the gain is fewer places to keep in step.
- 2026-12-16: `install_fresh_and_idempotent` and `install_update_keeps_seeds` failed before the manifest line and pass
  after it; `harness-check.sh` failed on the missing manifest entry too.
