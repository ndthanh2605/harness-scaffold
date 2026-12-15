# US-034 Validation

## Proof Strategy

Each reported loss is reproduced on the old script first, then shown to be
impossible on the new one by checking the files that were lost, not only the
exit code.

## Test Plan

| Layer | Cases |
| --- | --- |
| Unit | One `story_worktree_*` case per finding F1 to F5, and one for the ignored-path list |
| Integration | `validate.sh quick` with shellcheck on `PATH` |
| E2E | |
| Platform | F1 with real junctions (`mklink /J`) on Git Bash and with symlinks on WSL Debian; Linux CI `quick.yml` green |
| Performance | `remove` with a large ignored folder stays usable; record the time |
| Logs/Audit | |
| Model/Property | Not needed |

## Fixtures

Throwaway repos with a bare origin. F1 needs a junction at the top level, one
nested inside an ignored folder, and one that dangles.

## Commands

```text
TESTS_ONLY="<story_worktree cases>" bash tests/run.sh
bash scripts/validate.sh quick
```

## Acceptance Evidence

Pending: filled in when the story lands.
