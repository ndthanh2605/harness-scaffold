# US-061 Evidence-Stale Check Under a Hook's GIT_DIR

## Status

human_review

## Lane

normal

## Product Contract

The `warn: evidence:` check of `scripts/harness-check.sh` reports a stale
presented story when the harness sits in a subfolder of the repository, both
when run directly and when run from a pre-commit hook of a linked worktree
(which exports `GIT_DIR`). Source: `docs/HARNESS_BACKLOG.md` → "Evidence-Stale
Warning Is Blind Under GIT_DIR".

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` (Evidence-Stale Warning Is Blind Under GIT_DIR)
- `docs/stories/US-049-skill-frontmatter-and-hook-mode-checks.md` (the `hook_git` fix)

## Acceptance Criteria

- `ev_git` runs git with the same environment as `hook_git`: `GIT_DIR` and
  `GIT_WORK_TREE` unset when git finds the repository without them,
  `GIT_INDEX_FILE` kept.
- The changed-file lists the evidence check reads are relative to the harness
  folder, so they match declared files when the harness is in a subfolder.
- `tests/run.sh` case `evidence_stale_hook_subfolder` warns for a stale story
  with the harness in a subfolder of a linked worktree, run directly and from a
  real pre-commit hook; it is red before the change.

## Design Notes

- Domain rules: the check stays a warning; no gate result changes.

## Invariants & Flex

- `[INVARIANT]` The warning text and its gate behavior (warn only).
- `[FLEX]` How `ev_git` reuses `hook_git`.

## Declared Files

```files
scripts/harness-check.sh
tests/run.sh
docs/TEST_MATRIX.md
docs/stories/US-061-evidence-check-git-dir.md
docs/stories/US-061-evidence-check-git-dir.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | `TESTS_ONLY="evidence_stale_hook_subfolder evidence_stale_warns evidence_stale_silent evidence_stale_other_story evidence_stale_bundle_and_quick harness_check_hook_precommit" bash tests/run.sh` |
| E2E | the new case commits through a real pre-commit hook of a linked worktree |
| Platform | n/a |
| Release | full `validate.sh quick`, deferred to the final orchestrator pass |

## Stop Conditions

See `docs/templates/story.md`.

## Harness Delta

None.

## Workpad

`docs/stories/US-061-evidence-check-git-dir.workpad.md`.

## Evidence

See the workpad `## Validation`.
