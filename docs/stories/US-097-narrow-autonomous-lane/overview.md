# Overview

## Current Behavior

Every normal and high-risk story stops at `human_review` until a human approves
it in chat, so an agent or bot cannot finish even a zero-risk change unattended.
Orchestrated runs already approve after a clean independent `harness-supervise`
pass, but only under a per-session go-ahead, and a later backfill review found
two real defects such passes missed.

## Target Behavior

A repository opts in with `.harness/auto-lane` holding `on`. Intake may put a
normal-lane packet with 0 risk flags, no hard gate, no change under `.harness/`
or in `CLAUDE.md` and no L3 touch in the auto lane. At the end the agent moves
`human_review → merging` itself only when the deviation scan passes with no
deviation recorded, the quick rung is green, an independent supervise report is
clean, and a gardener diff sweep over the range has nits only; each is recorded
in the workpad. ff mode lands as today; PR mode opens the pull request and lets
the host merge. Any failure stops the story at `human_review`.

## Affected Users

- Agents and bots running stories in a repository that opts in.
- Humans of that repository, who stop approving zero-risk stories one by one.
- Every existing consumer: no change (no file is off).

## Affected Product Docs

- `docs/FEATURE_INTAKE.md` → Lanes (Auto), Intake Flow, Classification
- `docs/HARNESS.md` → `### State Machine` (**Auto lane**)
- `docs/ADOPTION.md` → "Optional: Auto Lane"
- `docs/GLOSSARY.md`

## Non-Goals

- A new skill, a script or a suite case.
- Auto for tiny or high-risk work.
- Merging, approving or enabling auto-merge from the agent in PR mode.
- Opting this repository in.
