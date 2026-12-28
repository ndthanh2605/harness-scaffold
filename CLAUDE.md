<!-- HARNESS:BEGIN -->
<!-- Managed by the harness-install skill. Content
     inside these markers is owned by the harness-scaffold template and is
     overwritten on reinstall/update — do not hand-edit it expecting the
     change to survive an update without recording a deviation. Content
     outside these markers (above or below) is yours: add project-specific
     instructions there and they are never touched by harness-install. -->
# Agent Operating Guide

This repository uses the Harness v0 operating model (see `docs/HARNESS.md`)
for human-agent collaboration: feature intake, risk-lane classification,
story packets, an execution state machine, and a validation ladder.

Agents work through this model for every task. Do not add new application
scaffolding, package tooling, CI, test runner config, or infrastructure
speculatively — add it only when a story explicitly calls for it. This rule
is about not adding *unrequested* structure; it applies the same way whether
this repository has no implementation yet or substantial existing
implementation already.

## Source Of Truth

Read in this order:

1. `README.md` for project status.
2. `docs/HARNESS.md` for the human-agent operating model.
3. `docs/FEATURE_INTAKE.md` before turning any prompt into work.
4. The user-provided spec or prompt, when one exists.
5. `docs/product/` for current product contracts.
6. `docs/ARCHITECTURE.md` before proposing implementation shape.
7. `docs/stories/` for story packets and backlog.
8. `docs/TEST_MATRIX.md` for proof status.
9. `docs/decisions/` for why important choices were made.
10. `.claude/skills/` for skill contracts:
    - `harness-intake` — feature intake, lane classification, story location (invoke at the start of every non-trivial task; tiny work states `Lane: tiny` instead)
    - `harness-gardener` — periodic weed sweep; a recurring failure pattern is tallied in `docs/GARDEN_LEDGER.md` and promoted to a check, not prose (see `docs/HARNESS.md` → `## Growth Rule`)
    - `harness-scout` — hand a cross-file "where is X, what calls X" search to an Explore subagent with a prompt that reads only enclosing definitions
    - `harness-git-worktree`, `harness-git-pull`, `harness-git-commit`, `harness-git-push` — git workflow contracts (use these, not the global commit-commands skills). Each story runs in its own worktree and branch and lands on `main` as a fast-forward; there is no PR merge step.

This harness does not ship with a project-specific `SPEC.md`. When the human
provides a spec for a new project, treat that spec as input material for the
first buildout. Derive product docs, story packets, architecture decisions, and
validation expectations from it. Product docs, stories, tests, and decisions
then become the living contract that agents should update as the system evolves.

## Task Loop

For every non-trivial task:

1. Invoke the `harness-intake` skill. It classifies the request, selects the
   execution lane, and locates or proposes the story packet. Do not proceed
   to step 2 until the skill produces a cleared Intake Report.
   - Trivial means work that fits the tiny lane as `docs/FEATURE_INTAKE.md` →
     `### Tiny` defines it (low-risk docs, copy, names, or narrow edits).
     State one line, `Lane: tiny`, and follow that lane's requirements
     instead of loading the skill. When in doubt, it is not trivial: invoke
     the skill.
2. Identify whether the input is a new spec, spec slice, change request, new
   initiative, maintenance request, or harness improvement.
3. Locate the affected product docs and story files.
4. Check `docs/TEST_MATRIX.md` for existing proof and gaps.
5. Work only inside the selected lane: tiny, normal, or high-risk.
   - Stay on the approved plan. When a surprise forces you across an
     `[INVARIANT]` (a declared signature, data model, dependency, file list, or
     an AC's proof method), do not improvise a workaround — follow the **Plan
     Deviation Protocol** (`docs/HARNESS.md`): stop, record it in the workpad
     `## Deviations`, and get it ratified.
6. Before finishing, ask:
   - Did product truth change?
   - Did architecture rules change?
   - Did we discover a repeated failure pattern?
   - Did the next agent need a clearer instruction?
   - Was the correct skill used for each git operation (worktree, commit, push, pull)?
   - Were any plan deviations recorded and ratified (not silently worked around)?
   - Were the workpad `## Judgment Calls` shown to the human, with the options
     considered? One they overrule becomes an `[INVARIANT]` or a decision record.
7. Update routine harness files directly, or add a proposal to
   `docs/HARNESS_BACKLOG.md` when the change is structural.

## Harness Change Policy

Agents may update directly:

- Story status and evidence.
- `docs/TEST_MATRIX.md` rows.
- Links from story packets to product docs.
- Validation notes and reports.
- Small clarifications tied to the current task.

Agents should ask for human confirmation before:

- Changing architecture direction.
- Removing validation requirements.
- Changing the source-of-truth hierarchy.
- Changing risk classification rules.
- Replacing the feature workflow.

## Done Definition

A task is done only when:

- The requested change is completed or the blocker is documented.
- Relevant docs, stories, and test matrix entries remain current.
- Validation was run via `scripts/validate.sh <rung>` (always at least
  `validate.sh quick`, which runs the `scripts/harness-check.sh` self-check).
  Project-specific rungs live in `.harness/` hooks; see `docs/HARNESS.md`
  → `## Validation Ladder`.
- Missing harness capabilities were added to `docs/HARNESS_BACKLOG.md`.
- The final response says what changed and what was not attempted.
<!-- HARNESS:END -->
