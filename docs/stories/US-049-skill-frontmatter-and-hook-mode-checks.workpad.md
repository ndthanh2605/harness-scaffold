# US-049 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-049-skill-frontmatter-and-hook-mode-checks.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-049-skill-frontmatter-and-hook-mode-checks@0c86ca3`

## Plan

- [ ] 1. Cases first: `harness_check_skill_frontmatter`, `harness_check_hook_symlink`, `harness_check_hook_precommit`; each red on the base
- [ ] 2. `harness-check.sh`: frontmatter check over `.claude/skills/*/SKILL.md`, bash builtins only
- [ ] 3. `harness-check.sh`: follow a symlinked hook to its target; hook git calls without the exported `GIT_DIR`
- [ ] 4. `docs/HARNESS.md`, `scripts/README.md`, `docs/TEST_MATRIX.md` row
- [ ] 5. Mutations on copies; new cases on Linux
- [ ] 6. `validate.sh quick` with shellcheck, message trace clean

## Acceptance Criteria

- [ ] AC1: one FAIL line per frontmatter defect, naming file and fix
- [ ] AC2: accepted forms pass; shipped skills pass
- [ ] AC3: symlinked hook judged by its target
- [ ] AC4: pre-commit in a linked worktree subfolder, index of the commit in progress
- [ ] AC5: message trace clean, `validate.sh quick` green with shellcheck

## Validation

- [ ] `TESTS_ONLY=... bash tests/run.sh` — new cases red on the base, green after
- [ ] `TESTS_JOBS=4 bash scripts/validate.sh quick` — whole gate

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

None.

## Notes

- 2026-12-24: synced the story branch with origin/main (rebased over `0c86ca3`, a tests-only fix). HEAD: 0c86ca3
- 2026-12-24: reproduced git's hook environment in a scratch repo (git 2.47.1.windows.1): a pre-commit hook of a linked worktree gets absolute `GIT_DIR` and `GIT_INDEX_FILE` (a `next-index-*.lock` for a partial commit); in the main worktree it gets no `GIT_DIR` and a relative `GIT_INDEX_FILE`.
