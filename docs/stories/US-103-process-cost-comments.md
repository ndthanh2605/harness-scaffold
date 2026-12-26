# US-103 Process-Cost Comments Restate the Scripts README Rule

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

<!-- An auto-lane story keeps normal here: intake writes `Lane: auto` in the
     workpad Notes (docs/FEATURE_INTAKE.md → Lanes, Auto). -->

## Blocked By

None.

## Product Contract

`scripts/README.md` → Shell Conventions is the one statement of the process
rules of the shipped scripts: the builtin rule and the `$(exec ...)` idiom (with
the last-command `exec`, helpers that set `REPLY`, and a here-string instead of
a pipe). A comment in a shipped script says only what is particular to its
site. This repository's quick rung flags a comment that restates those rules in
a common wording.

Source: backlog item "Process-Cost Comments Restate the Scripts README Rule"
(`docs/HARNESS_BACKLOG.md`, accepted by the human 2026-12-26); ledger row
`process-cost-rule-in-comments` in `docs/GARDEN_LEDGER.md`.

## Relevant Product Docs

- `scripts/README.md` → Shell Conventions

## Acceptance Criteria

- AC1: `scripts/README.md` states the `$(exec git ... 2>/dev/null)` idiom once,
  next to the existing process rule, and says the rules live there only.
- AC2: each per-site comment in `scripts/*.sh` and `.harness/*.example` whose
  only content is the process rule or the idiom is deleted; a comment that also
  says something particular to its site keeps that part.
- AC3: `tests/script-conventions.sh` fails on a comment (whole-line or
  trailing) in the common wordings of those rules, has no finding on the pruned
  tree, and a case proves each wording and the passing site-specific forms.

## Design Notes

- Commands: `bash tests/script-conventions.sh [<root>]` (unchanged usage).
- Domain rules: the check matches wording, not meaning (a comment check cannot
  tell a restatement from a site fact in general); it takes the phrasings the
  pruned sites used and none that a kept comment uses.

## Invariants & Flex

- `[INVARIANT]` Comment lines only in the shipped scripts; no code change.
- `[INVARIANT]` In the files siblings edit in parallel (story-ID regex lines of
  list-packets.sh, deviations.sh, harness-check.sh, new-story.sh,
  story-worktree.sh, .harness/deviation-scan.example; the opt-in `case` of
  harness-doctor.sh) no line within 5 lines of those is touched.
- `[INVARIANT]` `tests/run.sh` and `docs/TEST_MATRIX.md` are append-only.
- `[FLEX]` Which comments are pruned or trimmed, the README wording, the regex.

## Declared Files

```files
docs/stories/US-103-process-cost-comments.md
docs/stories/US-103-process-cost-comments.workpad.md
docs/HARNESS_BACKLOG.md
docs/TEST_MATRIX.md
scripts/README.md
scripts/deviations.sh
scripts/harness-check.sh
scripts/harness-doctor.sh
scripts/install-harness.sh
scripts/list-packets.sh
scripts/scout-hook.sh
scripts/story-worktree.sh
scripts/validate.sh
.harness/deviation-scan.example
tests/script-conventions.sh
tests/run.sh
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a (shell) |
| Integration | `tests/script-conventions.sh` on the tree (green); cases `script_conventions`, `script_conventions_more`, `script_conventions_comments` one at a time; red-before on bf52742 |
| E2E | n/a |
| Platform | shellcheck on the touched scripts; `bash scripts/harness-check.sh` |
| Release | n/a |
| Model/Property | n/a |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- A planned interface, signature, dependency, or data model does not work as
  specified and must change.
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.
- The only way to make something pass is a workaround, `TODO`/`FIXME`/`HACK`,
  or a suppressed warning / type error.
- An architecture constraint must be bent.

## Harness Delta

- `tests/script-conventions.sh` gains the `comment` rule (L1, quick rung).
- Ledger row `process-cost-rule-in-comments`: its L1 check now also covers the
  comment wordings; the count is left to the orchestrator.

## Workpad

Execution state lives in `docs/stories/US-103-process-cost-comments.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- `bash tests/script-conventions.sh` on the branch: `ok: script conventions: ... in 18 files, ... in the 10 that claim bash 3.2` (exit 0).
- Red-before: the new check run on the bf52742 tree reports 10 findings
  (harness-check.sh:75,865; install-harness.sh:94,835; list-packets.sh:140;
  story-worktree.sh:107,192,381; validate.sh:68; deviation-scan.example:70),
  exit 1; the bf52742 check passes the `script_conventions_comments` fixture
  (exit 0), the new one finds 7.
- `TESTS_ONLY=<case> bash tests/run.sh` for `script_conventions`,
  `script_conventions_more`, `script_conventions_comments`: each `ok`.
- shellcheck 0.12.0 on the 9 touched scripts, `tests/script-conventions.sh`
  and `tests/run.sh`: clean. `bash scripts/harness-check.sh`: see workpad.
- Supervise fixes (2026-12-26): the two remaining restating comments pruned,
  the `${#` false positive and the "of its own" wording fixed in the check,
  each with red-before; see the workpad `## Supervise fixes (2026-12-26)`.
- Not run: the full `validate.sh quick` (the orchestrator's final pass), so the
  full-run message trace for the new `viol` message is unproved here.
- Independent `harness-supervise`: not clean on b58f315 (two restating comments left; the rule matched `${#`); fixed in 345468d; re-check clean. `human_review → merging` approved by the orchestrator under the user's go-ahead.
- Orchestrator final pass: Git Bash `validate.sh quick` on 5c593a9: 199 passed, 5 n/a, shellcheck clean; `bash scripts/wsl-gate.sh quick` on 5d2a98f: 192 passed, 12 n/a; pushed bf52742..5d2a98f; Linux CI run 51922853916: 202 passed, 2 n/a.
