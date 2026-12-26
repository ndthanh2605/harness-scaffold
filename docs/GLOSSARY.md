# Glossary

## Agent

An AI coding collaborator operating inside the repository.

## Harness

The repo-level operating system that tells humans and agents how to turn intent
into safe product changes.

## Product Contract

The current expected behavior of the product. Product docs plus executable tests
become the living contract once implementation exists.

## Story Packet

A story-sized work file or folder that describes the product contract, affected
docs, design notes, and validation expectations for a feature.

## Feature Intake

The classification step that turns a prompt into tiny, normal (or auto), or
high-risk work before implementation begins.

## Harness Delta

A documentation, template, validation, backlog, or decision update that makes
future agent work safer or easier.

## Product Delta

A product-facing change such as code, tests, API shape, data model, or product
documentation.

## Story ID

The key a story packet's name starts with: a letter, then letters, digits or
`_`, a dash and digits (`US-007`, or a tracker key such as `R2D2-45` or
`MY_PROJ-1`). An epic prefix `E<digits>-` comes before a letter (`E07-US-007`),
so `E12-34` is a story ID, not an epic.

## Git Mode

How a story lands on the main branch, set in `.harness/git-mode`: `ff` (the
default, also when the file is absent) pushes it as a fast-forward; `pr` lands
it by a pull request that the host merges, for a protected main branch.

## Auto Lane

A normal-lane story that the agent lands without a human approval, when the
end-of-story checks stand in for it. Off unless `.harness/auto-lane` holds
`on`, a file only a human writes. Which stories qualify: `docs/FEATURE_INTAKE.md`
→ Lanes, Auto.
