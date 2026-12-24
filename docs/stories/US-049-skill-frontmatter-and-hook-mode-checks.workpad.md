# US-049 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-049-skill-frontmatter-and-hook-mode-checks.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-049-skill-frontmatter-and-hook-mode-checks@0c86ca3`

## Plan

- [x] 1. Cases first: `harness_check_skill_frontmatter`, `harness_check_hook_symlink`, `harness_check_hook_precommit`; each red on the base
- [x] 2. `harness-check.sh`: frontmatter check over `.claude/skills/*/SKILL.md`, bash builtins only
- [x] 3. `harness-check.sh`: follow a symlinked hook to its target; hook git calls without the exported `GIT_DIR`
- [x] 4. `docs/HARNESS.md`, `scripts/README.md`, `docs/TEST_MATRIX.md` row
- [x] 5. Mutations on copies; new cases on Linux
- [x] 6. `validate.sh quick` with shellcheck, message trace clean

## Acceptance Criteria

- [x] AC1: eleven broken skills give eleven FAIL lines, each naming file and fix
- [x] AC2: nine accepted forms pass beside every shipped skill
- [x] AC3: a link and a link to a link fail by the target's mode; a folder, an untracked file, a path outside the repository and a self-link warn
- [x] AC4: a partial commit passes on its own index, the next commit fails in the hook
- [x] AC5: 136 of 136, message trace clean, `validate:quick passed` with shellcheck

## Validation

- [x] `TESTS_ONLY=... bash tests/run.sh` — new cases red on the base, green after
- [x] `TESTS_JOBS=4 bash scripts/validate.sh quick` — whole gate, at `8bb3605`

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

None.

## Notes

- 2026-12-24: synced the story branch with origin/main (rebased over `0c86ca3`, a tests-only fix). HEAD: 0c86ca3
- 2026-12-24: reproduced git's hook environment in a scratch repo (git 2.47.1.windows.1): a pre-commit hook of a linked worktree gets absolute `GIT_DIR` and `GIT_INDEX_FILE` (a `next-index-*.lock` for a partial commit); in the main worktree it gets no `GIT_DIR` and a relative `GIT_INDEX_FILE`.
- 2026-12-24: checked the frontmatter rule against its sources. The Agent Skills specification requires `name` and `description`; Claude Code documents both as optional and `name` as free to differ from the folder. The story's rule is the stricter one, so a consumer's own Claude Code-valid skill can turn the gate red (recorded in the packet's Design Notes and Harness Delta, for the human to weigh).
- 2026-12-24: seen, not changed: the evidence-stale warning's git calls have the same `GIT_DIR` blind spot when a harness subfolder is checked from a linked worktree's pre-commit hook. It only warns, and this story is scoped to the hook check.
