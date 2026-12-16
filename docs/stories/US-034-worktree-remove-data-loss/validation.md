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

- Pushed `06fff9a..8893fe4` to origin/main on 2026-12-16. Linux CI `quick` run
  49704346802 green on `8893fe4`. The run before it (`12865d7`) was red: a fixture
  relied on a global git identity, which CI does not have.
- `validate.sh quick` on Git Bash with shellcheck, without a global git identity: 88
  cases, passed. WSL Debian at `cfb4104`: 86 passed, 1 not applicable.
- F1 to F5 and the later findings were reproduced on the old script and checked on
  the new one by the author and by an independent reviewer, with the files
  themselves compared. Details and mutations (36/36) are in the workpad.
