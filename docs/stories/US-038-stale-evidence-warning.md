# US-038 Warn When a Presented Story's Evidence Is Older Than Its Code

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Public contracts (the output of two shipped scripts), Existing behavior
(`validate.sh quick`). No hard gate: a warning is added and no check is removed.

## Product Contract

When code of a story in `human_review` changes after the story was presented, and its
workpad or its `docs/TEST_MATRIX.md` row was not renewed, `validate.sh quick` says so,
names the story, the files and what is out of date, and still passes.

Backlog: "Task Loop Step 6 Questions Are Prose That Checks Could Answer" (the check
proposed by US-037).

## Relevant Product Docs

- `docs/HARNESS.md` (Enforcement, L0; State Machine)
- `docs/stories/US-037-rule-ablation.workpad.md` (4 of 4 agents missed this)

## Acceptance Criteria

- AC1: `harness-check.sh` prints one `warn: evidence:` line per story in `human_review`
  with a declared file that changed, committed or not, after the story was presented,
  when the workpad or the matrix row is older than that change. The line names the
  packet, the files, what is out of date and what to do.
- AC2: It is silent when the workpad and the row are as new as the change; while the
  story is being presented; for files under `docs/`; and for a file that another story
  declares and is working on, or has recorded in its own workpad since.
- AC3: It never changes the exit code, and it is silent outside a git repository.
- AC4: `validate.sh quick` repeats these lines after its last line, where output cut
  with `tail` still shows them.
- AC5: The four "task A" clones of US-037 each get the warning. Replayed over the push
  history of the consumers, it is rare enough to be read: the count is recorded.
- AC6: No prose question is deleted from `CLAUDE.md`.

## Design Notes

- Measured before any code, on 146 past pushes that changed files outside `docs/`
  (scaffold 56, DienChan 67, LeanGoes-Dict 16, JustMessenger 7 commits). The proposal
  as written, `human_review` and `done`, would warn on 111 of them, because later
  stories and tiny fixes change files that old `done` stories also declare. Only
  `human_review`, with files covered by another story left out: 4.
- The reference point is the commit that set `human_review`, not `origin/main`: a story
  branch is not pushed before `merging`, so against `origin/main` the whole story
  counts as changed.

## Invariants & Flex

- `[INVARIANT]` Warn only; `done` stories are out of scope.
- `[INVARIANT]` No new configuration and no new file to install.
- `[FLEX]` Wording, the awk and git calls.

## Declared Files

```files
scripts/harness-check.sh
scripts/validate.sh
tests/run.sh
docs/HARNESS.md
docs/stories/US-038-stale-evidence-warning.md
docs/stories/US-038-stale-evidence-warning.workpad.md
docs/HARNESS_BACKLOG.md
docs/GARDEN_LEDGER.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | new cases in `tests/run.sh`, red first, each rule killed by a mutation; `bash scripts/validate.sh quick` |
| Integration | the new script on the four US-037 clones and on past states of the consumers |
| E2E | none |
| Platform | Git Bash; Linux CI after the push |
| Release | none |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`): record in the workpad
`## Deviations` when an acceptance criterion, its proof method, or the declared file
list has to change.

## Harness Delta

The warning, and its line in `docs/HARNESS.md`.

## Workpad

Execution state lives in `docs/stories/US-038-stale-evidence-warning.workpad.md`.

## Evidence

`bash scripts/validate.sh quick`: 92 of 92 cases, shellcheck clean, no skip. All four
US-037 task A clones get the warning; 5 stories are warned over 312 past states of four
repos. Every one of 21 mutations is caught. Details and limits: the workpad `## Notes`.

Pushed: 5a34d72..abd41ab to origin/main on 2026-12-16. Linux CI run 49815049066 green.
