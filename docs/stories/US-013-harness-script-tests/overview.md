# Overview

## Current Behavior

The scripts that keep this harness's gates honest (`scripts/harness-check.sh`,
`scripts/validate.sh`, `scripts/install-harness.sh`) have no committed tests.
Each past defect was proven with a throwaway fixture in a scratchpad, then
caught again only by `harness-supervise` (L2) or by a real consumer install.
The 2026-12-08 audit counted 6 of 13 `fix` commits as defects that L0 never
saw.

The git skills state their rules only in prose:

- `harness-git-commit` states the conventional types, the 72-character subject
  limit, and the required `Why:` line. Nothing checks them: 9 of 44 subjects
  exceed 72 characters and 3 are non-conventional squash merges.
- The secret-file patterns are written twice and have drifted. Commit step 1
  uses a glob list (`.env*`, `id_rsa*`, ...). Push step 4 uses a regex that
  misses `.envrc`, `.env_local`, and `.environment`, which the glob catches.
- With no upstream and no `origin/HEAD`, the push range comes out empty and the
  push scan "passes" while checking nothing. US-014 (`0bd0032`) fixed this in
  prose only.

## Target Behavior

- `bash tests/run.sh` runs a committed regression suite: one case per past
  gate defect, a golden install test, and cases for the two new scripts. It
  runs from a repo-local `.harness/quick`, so `bash scripts/validate.sh quick`
  fails on any of these regressions before review.
- `scripts/secret-scan.sh --staged | <range>` holds the only copy of the
  secret-file pattern. It fails closed on an empty or unresolvable range.
- `scripts/commit-lint.sh --message-file <f>` checks a commit message before
  `git commit -F <f>`.
- `harness-git-commit` and `harness-git-push` call the two scripts instead of
  restating the rules. Both scripts ship in the install manifest.

## Affected Users

- Agents committing and pushing in this repo and in every consumer repo (the
  two skills and two scripts ship).
- Maintainers of this repo (the regression suite runs on every `validate.sh
  quick`).

## Affected Product Docs

- `docs/HARNESS.md`: Validation Ladder, Growth Rule (rung 3: test or fixture).
- `docs/HARNESS_BACKLOG.md`: "Harness Scripts Have No Committed Tests
  (Including a Golden Install Test)" and "Commit Message Rules and Secret
  Patterns Live Only in Skill Prose". This story closes both.
- `docs/ROADMAP.md`: Phase 2b, first item.
- `.harness/README.md`: hook contract (a hook prints why before it exits).
- `scripts/README.md`: lists the shipped scripts.

## Non-Goals

- Scanning file *contents* for secrets. The scan checks paths only, as today.
- Linting commits over a push range. The range may hold other sessions'
  commits, which are accepted as-is (US-014 decision).
- shellcheck, bats, or any new dependency ("Shell Gates Are Not Linted"
  follows this story).
- CI on a second platform ("No CI Runs the Harness Gates on a Second
  Platform").
