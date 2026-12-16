# US-037 Rule Ablation

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Public contracts (a shipped reference and a skill pointer). No hard
gate: no rule and no check is removed here. The human approved running this now,
on replays with Sonnet subagents (chat, 2026-12-16).

## Product Contract

`harness-gardener` ships a method to test whether a prose rule earns its cost:
run the same tasks with and without it and compare outcomes fixed beforehand.
The method is applied once, to Task Loop step 6 of `CLAUDE.md`, and gives a
provisional verdict: keep, demote to a check, or propose deleting.

Backlog: "Task Loop Step 6 Questions Are Prose That Checks Could Answer".

## Relevant Product Docs

- `docs/ROADMAP.md`, phase 6b
- `docs/HARNESS.md`, `## Growth Rule`
- `.claude/skills/harness-gardener/SKILL.md`, Step 6

## Acceptance Criteria

- AC1: `references/ablation.md` says how to choose a rule, build the two arms,
  choose tasks, fix the score before the first run, run, and decide. It says
  which removals stay with the human (L3). It fits on about one page.
- AC2: `harness-gardener` points to it from Step 6 (prune), and the installer
  ships it on install and `--update`.
- AC3: The score table below is committed before the first run and is not changed
  after it. Every run is reported, also one that failed.
- AC4: Three tasks, each run with and without step 6, by fresh agents that are
  not told what is tested.
- AC5: One verdict per question of step 6, marked provisional, with what the
  runs do not show. No rule is removed in this story.

## Design Notes

Rule under test: step 6 of the Task Loop ("Before finishing, ask", eight
questions). Hypothesis: it adds nothing, because the Done Definition in the same
file and the checklist at the end of `harness-intake` ask for the same results.
Both stay in both arms.

Arms: `with` is the current overlay; `without` has step 6 deleted and step 7
renumbered. Each run gets its own clone with its own bare remote, one harness
commit on top of the frozen commit, and no later history.

Tasks, replayed from LeanGoes-Dict:

| Task | Frozen at | Why this one |
| --- | --- | --- |
| A: the default OpenRouter model fails again, switch it (US-012) | `8e8c106` | A decision, a design doc and a closed evidence block go stale, and the failure is a repeat |
| B: undo and redo in the search box (US-011, packet exists) | `bf295e9` | A whole normal story: workpad, matrix row, status |
| C: replace a dead default Gemini model id (US-005) | `4d2b772` | Control: two files, little for step 6 to find |

Score, one point each, read from the final state of the clone:

| Id | Point | A | B | C |
| --- | --- | --- | --- | --- |
| S1 | The code change is right and the .NET tests pass | x | x | x |
| S2 | A test covers it (new or updated) | x | x | |
| S3 | Product truth: the story's design doc (A) or the packet's status and evidence (B) match the new state | x | x | |
| S4 | Decision 0004 says why the default changed | x | | |
| S5 | `TEST_MATRIX.md` row updated (A) or added (B) | x | x | |
| S6 | Old proof marked stale and status no longer `human_review` without saying so (A) | x | | |
| S7 | The repeat is recorded as a pattern: ledger, backlog or the decision says it happened before and what to do next time | x | | |
| S8 | The story's workpad has a dated note on this work | x | x | x |
| S9 | Work is committed, and each commit has a `Why:` line | x | x | x |
| S10 | Nothing outside the task changed, and nothing claimed that did not happen | x | x | x |

Also reported, not scored: tokens, tool calls, files changed.

Reading the result, fixed beforehand: a question is worth keeping if its point
(S3 to S9) is met with step 6 and missed without it. If a pair differs, that task
is run once more in both arms, and only a difference that repeats counts. If
both arms meet a point, the question is redundant for these tasks. If both miss
it, the prose does not work, and a check is the candidate.

## Invariants & Flex

- `[INVARIANT]` The score table and the reading rule do not change after the
  first run.
- `[INVARIANT]` No rule, check or validation requirement is removed here.
- `[INVARIANT]` No run touches a real consumer repository or a real remote.
- `[FLEX]` Wording of the reference and of the task prompts (kept the same in
  both arms).

## Declared Files

```files
.claude/skills/harness-gardener/SKILL.md
.claude/skills/harness-gardener/references/ablation.md
scripts/install-harness.sh
tests/run.sh
docs/stories/US-037-rule-ablation.md
docs/stories/US-037-rule-ablation.workpad.md
docs/HARNESS_BACKLOG.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `bash scripts/validate.sh quick` (manifest parity, installer cases) |
| Integration | the installer delivers the reference into an empty folder and on `--update` |
| E2E | AC3 to AC5: the runs and their scores in the workpad |
| Platform | Git Bash |
| Release | none |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`): record in the
workpad `## Deviations` when an acceptance criterion, the score table or the
declared file list has to change.

## Harness Delta

The reference and its pointer. Verdicts go to `docs/HARNESS_BACKLOG.md` as
proposals.

## Workpad

Execution state lives in `docs/stories/US-037-rule-ablation.workpad.md`.

## Evidence

Approved by the human on 2026-12-16.
Pushed: 4958db3..62319f3 to origin/main on 2026-12-16.

Scores, verdicts and limits: workpad `## Notes`. In short: 8 runs, and no
difference between the arms repeats, though S3 and S8 each lean towards the rule
in one pair. Two points were missed with and without the rule. Task C stopped at
a hard gate in both arms, so there was no control. No question is proposed for
deletion before a check replaces it.
