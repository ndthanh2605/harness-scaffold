# US-051 Intake Settles Open Decisions

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Existing behavior (what `harness-intake` tells an agent to do before
a packet is written). No hard gate: the step adds questions and removes no
requirement. It becomes L3 if it changes a lane, a gate or a risk classification
rule; that is a stop condition below.

## Product Contract

Before an agent proposes a new story packet, or fills in a draft one, it settles
the decisions the packet depends on. It lists the decisions still open, looks up
the facts itself instead of asking for them, and asks the human only the decisions
whose prerequisites are settled, in one numbered round, each with a recommended
answer. It repeats until none is open, and skips the round when none is. The
human then sees a direction before the packet is written, not first at review.

Backlog: "Intake Does Not Settle Open Decisions Before the Story Is Written".

## Relevant Product Docs

- `.claude/skills/harness-intake/SKILL.md` (Step 4, Step 6 report)
- `docs/FEATURE_INTAKE.md` (lanes; the high-risk "ask if ambiguous" line)
- `docs/EVIDENCE.md` (docs or skills for agents: a cold start)

## Acceptance Criteria

- AC1: `harness-intake` Step 4 tells the agent, before it proposes a new packet
  or fills in a draft one, to: list the open decisions; look up facts instead of
  asking for them; ask only decisions whose prerequisites are settled, in one
  numbered round, each with a recommended answer; repeat until none is open;
  skip the round when none is.
- AC2: No lane, gate, hard gate or risk classification rule changes. Steps 2, 3,
  5 and 7 are unchanged; Step 6 gains at most one report line saying how many
  decisions were settled.
- AC3: The skill stays within the rule budget (`harness-check.sh` prints no
  `warn:` for it) and cites nothing that exists only in this repository.
- AC4: A cold start (`docs/EVIDENCE.md`): a fresh agent, given a throwaway copy
  of the repository with the new skill and one ambiguous request, nothing about
  this story, lists the open decisions, looks up facts itself, and asks one
  numbered round with a recommended answer for each. Two requests, recorded
  in `## Evidence` with what passed, what failed and where it guessed.
- AC5: Before the change, past workpads are searched for a rework traced to an
  unsettled decision; what was found, or that none was, is recorded in
  `## Evidence`.

## Design Notes

- The new text sits in Step 4 because that is where a packet is proposed or a
  draft is found; Step 3 has already chosen the lane, so the questions cannot
  move it.
- `docs/FEATURE_INTAKE.md` is not changed: its flow ends at the lane choice, and
  the skill, which every task runs, now holds the step for every lane that
  writes a packet. Its high-risk line "Ask for human confirmation before
  implementation if direction is ambiguous" stays as it is.
- Tiny-lane work has no packet and is not covered.

## Invariants & Flex

- `[INVARIANT]` The lane table, the hard gates, the risk checklist and the
  status gates stay as they are. Needing to change one is L3: stop and report.
- `[INVARIANT]` AC4's proof method is a cold start by a fresh agent, not a
  reading by the author.
- `[FLEX]` Wording, the order of the sub-steps, whether the report line is added.

## Declared Files

```files
.claude/skills/harness-intake/SKILL.md
docs/stories/US-051-intake-settles-open-decisions.md
docs/stories/US-051-intake-settles-open-decisions.workpad.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
```

## Validation

Kind: docs or skills for agents (`docs/EVIDENCE.md`).

| Layer | Expected proof |
| --- | --- |
| Unit | `bash scripts/validate.sh quick` (harness-check, rule budget, shipped-file citations, installer cases) |
| Integration | none: the installer already ships the skill file |
| E2E | AC4: cold start by a fresh agent on two ambiguous requests |
| Platform | none: prose only |
| Release | none |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- The step can only work by changing a lane, a gate or a risk classification
  rule (L3).
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.

## Harness Delta

`harness-intake` Step 4 settles open decisions before a packet; Step 6 reports
how many were settled.

## Workpad

Execution state lives in `docs/stories/US-051-intake-settles-open-decisions.workpad.md`.

## Evidence

- AC1, AC2: `git diff 0c86ca3 HEAD -- .claude/skills/harness-intake/SKILL.md`
  removes no line. It adds the four sub-steps and the skip rule to Step 4 and
  one `**Open decisions:**` line to the Step 6 report. The lane table, hard gates,
  risk checklist and Steps 2, 3, 5 and 7 are unchanged.
- AC3: the skill is 185 lines (budget 200); `harness-check.sh` prints no `warn:`
  and no citation violation; the skill names no story ID.
- AC4: cold start by two fresh agents (one Sonnet, one Opus). Each got a
  `git archive` copy of `b435fba` with this story's packet and workpad removed,
  one request and the skill's path. The copy still held the backlog item
  "Intake Does Not Settle Open Decisions Before the Story Is Written" (its
  Suggested Improvement states the expected behavior) and the ROADMAP line
  naming US-051, so these two runs were not fully blind. Neither created a file.
  - "Add a check that flags a story whose workpad hasn't been updated for a while"
    (Sonnet): it looked up the existing stale-evidence warning, the open backlog
    item and the story list itself, then asked one numbered round of four
    decisions (what "a while" means, which statuses, warn or fail, whether to
    remove a prose question), each with a recommendation and a reason. It held
    back the threshold for a second round because it depends on question 1, and
    its report read "4 waiting for answers", "Cleared to proceed: no".
  - "Add a --dry-run option to the installer" (Opus): it found in the installer,
    `tests/run.sh` and the done story that owns it that the option already
    exists, said so with the facts, and asked one numbered question (what to
    change: nothing, a defect, or another tool) with a recommended answer.
  - Where they guessed or found the text unclear: one agent read "these
    questions never change the lane" as conflicting with a lane that depends on
    the answer. Fixed in `bee6096` (an answer that changes the scope reruns
    Step 3); the third run below checks that wording. Outside this
    story: no path for a request that is already done, Step 1 does not point to
    the backlog or the code, and the order of question round, proposal and report
    in one message is not stated (reported to the orchestrator, not filed).
  - Third run, blind: a fresh general-purpose agent on a `git archive` copy of
    `fa4f587` (the rebased branch with the final wording; `bee6096` became
    `b156a9a`) with the US-051 packet and workpad, the backlog item, the ROADMAP
    US-051 line, the TEST_MATRIX US-051 row and one US-051 mention in the US-050
    workpad removed; `grep -rn US-051` and a grep for the backlog title found
    nothing. Request: "Add a check that flags a story whose workpad hasn't been
    updated for a while." Round 1: normal lane, 2 flags, no hard gate, facts
    looked up (the US-038 precedent, worktrees making workpads on `main` look
    stale), five numbered questions with a recommendation each, "Open decisions:
    5 waiting for answers", "Cleared to proceed: no", and "If any answer widens
    the scope (for example "fail" instead of "warn", or covering `done`
    stories), I will run the risk classification again before writing the
    packet." Answer given: "it should also block `done`, and also check
    docs/ROADMAP.md". Round 2: "Lane: normal, with stronger validation (Step 3
    run again on the wider scope)", "Risk flags: 2 ... The scope is wider (it
    blocks and covers `done`), but the count is still 2", "Hard gate: no", new
    facts looked up (ROADMAP is not installed, so the rule must skip a missing
    file; the existing ROADMAP rule in `harness-check.sh`), "2 settled with the
    human ..., 4 waiting for answers", and a second numbered round with
    recommendations. Verdict: PASS, it reran Step 3 on the wider scope. Where it
    guessed: it noticed the unused ID US-051 and proposed US-055; nothing else
    about this story reached it. No file created.
- AC5: one rework in 48 workpads traces to an unsettled decision: US-042, where
  the packet took "integration proof deferred" without asking and the human chose
  "prove now" at the rework gate (its workpad D2). Search and the four other
  matches are in the workpad Notes.
- Gate at `bee6096`: shellcheck 0.12.0 on `PATH`, `TESTS_JOBS=4 bash
  scripts/validate.sh quick`: 54 packets, shellcheck clean, all 133 cases passed,
  `=== validate:quick passed ===`, 2444 s on a machine running other stories'
  gates. `bash .harness/deviation-scan.example`: clean.
- Rebased onto `story/US-050-supervise-checks-acceptance-criteria`
  (`c73dc0e`); only conflict `docs/TEST_MATRIX.md`, all rows kept. After the
  rebase only `bash scripts/harness-check.sh` was run here (54 packets, no
  violations); the quick gate on the rebased branch is left to the
  orchestrator's combined run.
- Supervise (orchestrator) found two evidence gaps, no code defect; both are
  closed above. Not done: no consumer-repo run.
- Landed: pushed `c8743f3..4821035` to `origin/main` on 2026-12-24, together with
  the tiny lane and US-050, after one `validate.sh quick` pass on `4821035`
  (133 of 133 cases). CI run 51578039801 on `ubuntu-latest` green (44 s).
