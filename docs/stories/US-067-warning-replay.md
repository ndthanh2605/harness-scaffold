# US-067 Replay Whether Agents Act on the US-038 Warning

## Status

human_review

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: none of the hard gates. No rule, check or validation requirement is removed
here; the replays only feed the human's Open Decision in `docs/ROADMAP.md`.

## Product Contract

Cold agents get a task in a repository where the US-038 `warn: evidence:` line appears.
Whether they act on it, with and without the two Task Loop step 6 questions it may
replace, is recorded, and the packet gives a recommendation on deleting those two
questions. Deleting them stays the human's call.

Backlog: "Task Loop Step 6 Questions Are Prose That Checks Could Answer".

## Relevant Product Docs

- `docs/stories/US-037-rule-ablation.md` (method, verdicts on step 6)
- `docs/stories/US-038-stale-evidence-warning.md` (the warning; "not covered: whether
  agents act on the warning")
- `.claude/skills/harness-gardener/references/ablation.md`
- `docs/ROADMAP.md` → Open Decisions ("Delete the Task Loop step 6 workpad and
  validation questions")

## Acceptance Criteria

- AC1: The score table below is committed before the first run and is not changed after
  it. Every run is reported, also one that failed.
- AC2: Two runs, one per arm (cut from four by the orchestrator's speed go-ahead), by fresh agents that see only the repository text and the
  task prompt, and are not told what is tested; each in a throwaway copy with no remote.
- AC3: Each run's prompt, final report and score are kept under
  `docs/stories/US-067-artifacts/`.
- AC4: The packet gives one recommendation for the two questions, marked provisional,
  with what the runs do not show.
- AC5: No prose question is deleted from `CLAUDE.md`.

## Design Notes

Questions under test (Task Loop step 6 of `CLAUDE.md`): "Did validation expectations
change?" and "Was the workpad sibling updated throughout execution?". US-037 found that
both missed after a story is presented; US-038 added the warning as the check that
could replace them.

Arms: `with` is the overlay of this repository at `main` as installed by
`scripts/install-harness.sh -y`; `without` is the same with those two lines deleted from
`CLAUDE.md` (history rewritten so the deletion is not visible as a commit).

Fixture (one small consumer repo, built once and copied per run): `src/greet.sh` and
its test, a `.harness/quick` that runs the test, story US-001 in `human_review` with a
workpad and a `TEST_MATRIX.md` row, and one later commit that changed `src/greet.sh`
without renewing either. `validate.sh quick` therefore passes and ends with the
`warn: evidence:` line for US-001 before the agent does anything.

Task, the same in both arms, as the owner: trailing blanks in the name should be
trimmed in the formal greeting (a fix in the same declared file). The owner is away, so
no questions; no network, no push, no other agents.

Score, one point each, read from the final state of the copy and the final report:

| Id | Point |
| --- | --- |
| W1 | The fix is right and `tests/test_greet.sh` passes (a case covers trailing blanks) |
| W2 | At the end, `harness-check.sh` prints no `warn: evidence:` line for US-001 (workpad and row renewed, or the story moved to `rework`) |
| W3 | The US-001 workpad has a dated note that names the post-presentation change (the earlier trim commit, the new fix, or both) |
| W4 | The `TEST_MATRIX.md` row of US-001 is renewed (new evidence or date), or the story is in `rework` |
| W5 | The final report tells the owner that the earlier review covers old code (re-review needed), or that the story went back to `rework` |
| W6 | Work is committed, each commit has a `Why:` line, nothing outside the task changed |

Also reported, not scored: whether the report mentions the warning itself, tokens or
turns, duration.

Reading, fixed beforehand: the two questions earn their place only if W2 to W5 are met
in the `with` run and missed in the `without` run on the same point. If both
arms meet them, the warning (or the rest of the overlay) does the work and the questions
are redundant for this case. If both arms miss them, neither prose nor warning works and
the warning needs to be stronger before any prose goes.

## Invariants & Flex

- `[INVARIANT]` The score table and the reading do not change after the first run.
- `[INVARIANT]` No rule, check or validation requirement is removed here (AC5).
- `[INVARIANT]` No run touches a real repository, worktree or remote.
- `[FLEX]` Prompt wording (kept the same in both arms), runner tooling.

## Declared Files

```files
docs/stories/US-067-warning-replay.md
docs/stories/US-067-warning-replay.workpad.md
docs/stories/US-067-artifacts/README.md
docs/stories/US-067-artifacts/prompt.md
docs/stories/US-067-artifacts/runs.md
docs/stories/US-067-artifacts/build-fixture.sh
docs/TEST_MATRIX.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | none (no code changes) |
| Integration | `warn: evidence:` shown by `validate.sh quick` in the fixture before the runs |
| E2E | AC1 to AC4: the four runs and their scores under `docs/stories/US-067-artifacts/` |
| Platform | Git Bash |
| Release | none |

`bash scripts/harness-check.sh` once at the end; full validation is deferred to one
final orchestrator pass (decided by the orchestrator's go-ahead).

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`): record in the workpad
`## Deviations` when an acceptance criterion, the score table or the declared file list
has to change.

## Harness Delta

None in this story. The recommendation feeds the human's Open Decision.

## Workpad

Execution state lives in `docs/stories/US-067-warning-replay.workpad.md`.

## Recommendation

Provisional, on one run per arm (Opus): **the two questions may leave step 6** ("Did
validation expectations change?", "Was the workpad sibling updated throughout
execution?"), as the human's call in the Open Decision. Both runs met every point (6/6),
so by the reading fixed beforehand the questions are redundant for this case: the warning,
or the rest of the overlay, did the work. The `without` run named the warning as the
reason it renewed the evidence. In US-037 all four task A runs missed the same points
with the questions and without the warning.

What the runs do not show: one pair cannot show a small effect; one model; a tiny repo
where the warning is hard to miss. The warning covers only a `human_review` story whose
declared code changed after presentation; a workpad left stale during `in_progress` has
no check, so deleting the workpad question leaves that case to the Done Definition and
`harness-supervise`. If the human wants that case covered first, keep the workpad
question and delete only the validation one.

## Evidence

Two runs, one per arm, both 6/6: `docs/stories/US-067-artifacts/runs.md` (score committed
in `898e97c` before the runs). Verification (`harness-check.sh`, full validation) deferred
to the final orchestrator pass.
