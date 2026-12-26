# Validation

## Proof Strategy

ff mode is proven unchanged by the existing new-story and story-worktree cases
plus `git_mode_absent_is_ff`; PR mode and the fail-closed rule by three new cases.
The message trace of `tests/run.sh` requires a case for every new `fail`/`usage`
line in both scripts; the four cases print each. Skill and doc text is reviewed
in the diff.

## Test Plan

| Layer | Cases |
| --- | --- |
| Unit | `git_mode_unknown_fails_closed`, `new_story_pr_mode` |
| Integration | `git_mode_absent_is_ff`, `story_worktree_pr_mode` (bare origin, a squash merge made with `git commit-tree`), all existing `story_worktree_*` and `new_story_*` cases |
| E2E | `bash scripts/validate.sh quick` (one final orchestrator pass) |
| Platform | Git Bash (final pass); Linux CI |
| Performance | n/a |
| Logs/Audit | n/a |
| Model/Property | n/a |

## Fixtures

`new_fixture` and `mk_wt_repo` of `tests/run.sh`, with `.harness/git-mode`
written into the copy (`pr\r\n` once, to prove line ends are ignored).

## Commands

```text
TESTS_ONLY="git_mode_absent_is_ff git_mode_unknown_fails_closed new_story_pr_mode story_worktree_pr_mode" bash tests/run.sh
bash tests/run.sh
bash scripts/validate.sh quick
```

## Acceptance Evidence

Deferred to the orchestrator's final verification pass (speed mode; see workpad).
