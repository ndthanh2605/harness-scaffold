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
- [ ] 7. Rework after review: D1 (`name` defects warn), supervise mutant J, rebase, rerun the cases and mutants (files edited, nothing run beyond `bash -n` and shellcheck)

## Acceptance Criteria

- [ ] AC1 (D1): nine skills without a closed block or a `description` give nine FAIL lines; three with only a `name` defect give a `warn:` line and exit 0 — not run yet
- [ ] AC2: nine accepted forms give neither a FAIL nor a frontmatter `warn:`, beside every shipped skill — not run yet
- [x] AC3: a link and a link to a link fail by the target's mode; a folder, an untracked file, a path outside the repository and a self-link warn
- [x] AC4: a partial commit passes on its own index, the next commit fails in the hook
- [ ] AC5: every new message has a case, `validate:quick passed` with shellcheck — was true at `8bb3605` (136 of 136); the full gate on the rebased head runs at landing

## Validation

- [x] `TESTS_ONLY=... bash tests/run.sh` — new cases red on the base, green after (version before D1)
- [x] `TESTS_JOBS=4 bash scripts/validate.sh quick` — whole gate, at `8bb3605` (version before D1)
- [ ] `TESTS_ONLY=... bash tests/run.sh`, `bash scripts/harness-check.sh`, shellcheck — on the rebased rework

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — A `name` defect warns instead of failing  (status: ratified)
- Planned: AC1 failed (`FAIL:`) a `SKILL.md` for each of: no closed frontmatter block, `name` missing or empty, `description` missing or empty, `name` other than the folder.
- Actual / proposed: two levels. `FAIL:` only for no closed block and for a missing or empty `description`; `warn:` for a missing or empty `name` and for a `name` other than the folder. AC1, AC2, the Product Contract and Harness Delta changed with it.
- Crosses invariant: the behavior AC1 fixed (an AC change).
- Why: Claude Code accepts a skill without `name` or with another one, so a consumer's own working skill would have turned the gate red after an update.
- Resolution: ratified by the human, 2026-12-24, in the coordinator chat, in answer to the consumer-risk point of this story's report (relayed by the coordinator).

## Notes

- 2026-12-24: synced the story branch with origin/main (rebased over `0c86ca3`, a tests-only fix). HEAD: 0c86ca3
- 2026-12-24: reproduced git's hook environment in a scratch repo (git 2.47.1.windows.1): a pre-commit hook of a linked worktree gets absolute `GIT_DIR` and `GIT_INDEX_FILE` (a `next-index-*.lock` for a partial commit); in the main worktree it gets no `GIT_DIR` and a relative `GIT_INDEX_FILE`.
- 2026-12-24: checked the frontmatter rule against its sources. The Agent Skills specification requires `name` and `description`; Claude Code documents both as optional and `name` as free to differ from the folder. The story's rule is the stricter one, so a consumer's own Claude Code-valid skill can turn the gate red (recorded in the packet's Design Notes and Harness Delta, for the human to weigh).
- 2026-12-24: seen, not changed: the evidence-stale warning's git calls have the same `GIT_DIR` blind spot when a harness subfolder is checked from a linked worktree's pre-commit hook. It only warns, and this story is scoped to the hook check.
- 2026-12-24: rework requested by the coordinator (D1, and supervise's mutant J: the `key=""` reset had no case). Stopped before validation: Windows could not start `git.exe` (`STATUS_INSUFFICIENT_RESOURCES`; the `System` process, PID 4, held about 8.4 million handles). The orchestrator asked to stop until a reboot, with no other route for git.
- State on the branch: three commits (`17907d0`, `8bb3605`, `927d9f8`), not yet rebased. Uncommitted edits: `scripts/harness-check.sh`, `tests/run.sh`, `docs/HARNESS.md`, `scripts/README.md`, `docs/TEST_MATRIX.md`, this packet and workpad.
- Remaining steps, in order:
  1. Run `TESTS_ONLY="harness_check_skill_frontmatter harness_check_hook_symlink harness_check_hook_precommit harness_check_hook_exec_bit harness_check_packet_rules harness_check_rare_messages budget_non_numeric" bash tests/run.sh`, and shellcheck (on PATH from the WinGet `koalaman.shellcheck` package folder).
  2. Run the same with `TESTS_TRACE=1`: no `message trace` line may name a frontmatter or hook line of `scripts/harness-check.sh` (lines of other messages are expected with `TESTS_ONLY`).
  3. Mutants on copies, against `harness_check_skill_frontmatter`; each must be caught: J the `key=""` reset removed; the `name` warning turned into `viol`; the folder warning turned into `viol`; either `name` warning removed; the `description` or closed-block `viol` turned into `warn` or removed; block indicator read as a value; continuation lines ignored; BOM kept; nested key counted; quotes kept; trailing comment kept.
  4. Commit (harness-git-commit), then `git fetch origin` and rebase onto `origin/main`. Expected conflict: `docs/TEST_MATRIX.md` only — keep both rows, US-048 first, and for US-049 the row text that says `warns`.
  5. Rerun step 1 and `bash scripts/harness-check.sh` on the rebased head, replace the first two lines of `## Evidence` with the results (the full gate is run by the orchestrator at landing), tick AC1, AC2 and step 7, keep `human_review`, commit, leave the tree clean, do not push.
