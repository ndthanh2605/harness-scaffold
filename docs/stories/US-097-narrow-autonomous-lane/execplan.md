# US-097 Narrow Autonomous Lane — Exec Plan

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Workpad

Execution state lives in `docs/stories/US-097-narrow-autonomous-lane/workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/high-risk-story/workpad.md`
with this bundle; the agent fills it in at the `todo → in_progress` transition.

## Blocked By

- US-096 (PR mode for a protected main branch; landed)

## Goal

A repository that opts in lets an agent finish a zero-risk normal-lane story
unattended: the agent moves `human_review → merging` itself after mechanical and
independent checks, instead of waiting for a human approval in chat. Everything
else still stops at `human_review`.

## Scope

In scope:

- `docs/FEATURE_INTAKE.md` → Lanes: an `Auto` lane (opt-in, 0 flags, no hard
  gate, existing normal-lane packet, no change under `.harness/` or in
  `CLAUDE.md`, no L3 touch, `.harness/deviation-scan` enabled); the Intake Flow
  and Classification blocks name it.
- `docs/HARNESS.md` → `### State Machine`: the `human_review → merging` row and an
  **Auto lane** paragraph with the five end checks (intake conditions over the
  range; deviation scan with no deviation recorded; `validate.sh quick` green;
  clean independent `harness-supervise`; `harness-gardener diff` over the range
  with nits only, recorded in the workpad), the ff and PR endings, and the drop
  rule.
- The opt-in switch `.harness/auto-lane` holding `on`; only a human writes it.
- `harness-intake` (lane choice, report value, principle row, Step 7 line),
  `harness-supervise` (what a clean report is; same report for every lane),
  `harness-gardener` (diff over a story range: report in the workpad, `Last
  sweep` does not move), `harness-git-push` PR Mode (gardener report in the PR
  body), `docs/ADOPTION.md` (how to opt in), `docs/GLOSSARY.md`.
- Follow-up from US-096 assigned by the orchestrator: `harness-git-pull` step 3
  merges, never rebases, a pushed PR-mode story branch.

Out of scope:

- Any script or suite case: the switch is read by the agent, not a script, and
  an absent or unknown value is off, so there is nothing to fail closed on.
- An auto lane for tiny work (it already lands without review) or high-risk work.
- Turning on host auto-merge or merging from the agent in PR mode.
- Opting this repository in.
- `docs/ROADMAP.md`, `docs/HARNESS_BACKLOG.md` (orchestrator closes out).

## Invariants & Flex

- `[INVARIANT]` Default off for every existing consumer: no `.harness/auto-lane`,
  or anything other than `on`, leaves the state machine as it was.
- `[INVARIANT]` The agent never writes `.harness/auto-lane`, and a story that
  changes anything under `.harness/` or in `CLAUDE.md` is never auto.
- `[INVARIANT]` In PR mode the agent never merges, approves or turns on
  auto-merge.
- `[INVARIANT]` Any failed check stops the story at `human_review` and it stays
  in the normal lane.
- `[INVARIANT]` No new skill. No shipped file cites a story number, this
  repository's ledger ids or a path that only resolves here.
- `[FLEX]` Wording, where each skill states the lane, the name of the switch file.

## Declared Files

```files
.claude/skills/harness-intake/SKILL.md
.claude/skills/harness-supervise/SKILL.md
.claude/skills/harness-gardener/SKILL.md
.claude/skills/harness-git-push/SKILL.md
.claude/skills/harness-git-pull/SKILL.md
docs/FEATURE_INTAKE.md
docs/HARNESS.md
docs/ADOPTION.md
docs/GLOSSARY.md
docs/TEST_MATRIX.md
docs/stories/US-097-narrow-autonomous-lane/overview.md
docs/stories/US-097-narrow-autonomous-lane/design.md
docs/stories/US-097-narrow-autonomous-lane/execplan.md
docs/stories/US-097-narrow-autonomous-lane/validation.md
docs/stories/US-097-narrow-autonomous-lane/workpad.md
```

## Acceptance Criteria

- AC1: `docs/FEATURE_INTAKE.md` defines the Auto lane with its opt-in and intake
  conditions, and `harness-intake` can report `Lane: auto` only under them.
  Proof: review of the diff.
- AC2: `docs/HARNESS.md` → State Machine states the five end checks, that the
  agent records each with its proof in the workpad, the ff and PR endings (PR:
  open the pull request, never merge), and the drop rule. Proof: review of the
  diff.
- AC3: Every auto-lane range gets a `harness-gardener diff` sweep recorded in the
  workpad before `merging`; a finding that is not a nit drops the story to
  `human_review` (`docs/HARNESS.md`, `harness-gardener`). Proof: review of the diff.
- AC4: The lane is off unless `.harness/auto-lane` holds `on`, written by a human
  (`docs/ADOPTION.md`, `docs/FEATURE_INTAKE.md`, `docs/HARNESS.md`). Proof:
  review of the diff; no script reads the file.
- AC5: `harness-git-pull` step 3 says that in PR mode a pushed story branch takes
  the default branch in by merge, never rebase. Proof: review of the diff.
- AC6: No shipped file cites a story number. Proof: `bash scripts/validate.sh
  quick` (the story-ID rule of `harness-check.sh`), in the final pass.

## Risk Classification

Risk flags:

- Relaxes human review for a lane (L3: feature workflow, and a weaker review
  requirement for that lane), approved by the human 2026-12-26.

Hard gates:

- "Removing or weakening validation requirements" for the lane; approved at L3.

## Work Phases

1. Discovery: Lanes, State Machine (with **Git mode**), intake, supervise,
   gardener and git skills; Phase 5 precondition recheck.
2. Design: decisions in the workpad.
3. Validation planning: docs only; the quick rung in the final pass.
4. Implementation.
5. Verification: deferred to the orchestrator's one final pass (speed mode).
6. Harness update: docs and skills listed above.

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) when the lane
would need a script, a new skill, a file outside `## Declared Files`, or would
change the flow of a repository that has not opted in.

## Harness Delta

An opt-in auto lane: intake may choose it, and five recorded checks (including
an independent supervise pass and a gardener diff sweep) stand in for the human
approval at `human_review → merging`.

## Evidence

Docs and skill text only; the doctor skip for `.harness/auto-lane` was added in a984fcc. Phase 5 precondition recheck (workpad): not confirmed for US-089..US-093 (no supervise pass, no gardener sweep since 4093cca); this repository is not opted in. Phase 21 final pass (orchestrator, speed mode, 2026-12-26): Git Bash `validate.sh quick` on 7f10182 failed 4 of 186 cases (`deviations_filter_story`, `doctor_clean_install`, `doctor_lists_problems`, `cdpath_root_lookup`), fixed in a984fcc; the 4 cases then passed with shellcheck 0.12.0 clean; `bash scripts/wsl-gate.sh` on a984fcc: 174 passed, 12 n/a, exit 0; pushed 934d6d5..a984fcc; Linux CI run 51895626266 green. Red-before proofs and a per-story independent review were skipped (speed mode).
