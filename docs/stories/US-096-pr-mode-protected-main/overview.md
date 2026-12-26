# Overview

## Current Behavior

Every story writes to the main branch twice: the packet is committed and pushed
there before `story-worktree.sh start`, and the finished story lands as a
fast-forward push (`harness-git-push`, "No PR is created or required"). A host
that protects the main branch refuses both pushes, so the harness cannot run on
such a repository. Pushing the packet first is also what keeps two people from
taking the same local story number.

## Target Behavior

`.harness/git-mode` declares the flow. No file, or `ff`, is today's flow,
unchanged. `pr`: the story branch is made before the packet exists, the packet is
committed on it, the story's ID is its tracker key, the close-out (status `done`,
Evidence, test matrix, backlog/roadmap) is the last commit before review, the
agent pushes the story branch and opens a pull request carrying the
`harness-supervise` report, the PR review is the human review, and the host's
merge is `merging → done`. The agent never merges. `story-worktree.sh remove`
accepts a squash or rebase merge. Any other value fails closed.

## Affected Users

- Agents running stories in a consumer repository with a protected main branch.
- Humans reviewing those stories as pull requests.
- Every existing consumer: no change (no file is ff).

## Affected Product Docs

- `docs/HARNESS.md` → `### State Machine` (**Git mode**)
- `docs/ADOPTION.md` → "Optional: Protected Main Branch (PR Mode)"
- `docs/FEATURE_INTAKE.md` → Output
- `.harness/README.md` → "Optional: git mode"
- `scripts/README.md`, `docs/GLOSSARY.md`

## Non-Goals

- Detecting protection from the host's API.
- Merging, approving or auto-merging from the agent.
- A new story-ID shape.
- Changing `harness-git-pull` (left as an open item).
