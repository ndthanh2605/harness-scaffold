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

## Git Mode

How a story lands on the main branch, set in `.harness/git-mode`: `ff` (the
default, also when the file is absent) pushes it as a fast-forward; `pr` lands
it by a pull request that the host merges, for a protected main branch.

## Auto Lane

A normal-lane story with 0 risk flags and no hard gate that the agent lands
without a human approval, after a green quick rung, a clean independent
supervise pass and a gardener diff sweep with nits only. Off unless
`.harness/auto-lane` holds `on`, a file only a human writes.
