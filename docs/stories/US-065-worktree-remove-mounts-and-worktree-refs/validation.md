# US-065 Validation

## Proof Strategy

Each case builds the losing state in a throwaway repo and checks that the data
survives (the mounted file, the ref and its commit), not only the exit code.

## Test Plan

| Layer | Cases |
| --- | --- |
| Unit | `story_worktree_remove_mount_point`, `story_worktree_remove_worktree_refs` in `tests/run.sh` |
| Integration | `validate.sh quick` |
| E2E | |
| Platform | Mount case runs on Linux where `unshare -Urm` works; not applicable on Windows (volume mount points need admin; the reparse-point path is covered by `story_worktree_remove_volume_junction`) |
| Performance | |
| Logs/Audit | |
| Model/Property | Not needed |

## Fixtures

`mk_started_repo`. Mount: a bind mount of an outside folder into the worktree's
ignored `vendor/`, inside `unshare -Urm`. Refs: one per-worktree ref at a landed
commit, one at an unlanded commit.

## Commands

```text
TESTS_ONLY="story_worktree_remove_mount_point story_worktree_remove_worktree_refs" bash tests/run.sh
bash scripts/validate.sh quick
```

## Acceptance Evidence

Deferred to the orchestrator's final verification pass (see workpad D1).
