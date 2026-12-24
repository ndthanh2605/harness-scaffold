# US-049 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-049-skill-frontmatter-and-hook-mode-checks.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-049-skill-frontmatter-and-hook-mode-checks@c8743f3`

## Plan

- [x] 1. Cases first: `harness_check_skill_frontmatter`, `harness_check_hook_symlink`, `harness_check_hook_precommit`; each red on the base
- [x] 2. `harness-check.sh`: frontmatter check over `.claude/skills/*/SKILL.md`, bash builtins only
- [x] 3. `harness-check.sh`: follow a symlinked hook to its target; hook git calls without the exported `GIT_DIR`
- [x] 4. `docs/HARNESS.md`, `scripts/README.md`, `docs/TEST_MATRIX.md` row
- [x] 5. Mutations on copies; new cases on Linux
- [x] 6. `validate.sh quick` with shellcheck, message trace clean
- [x] 7. Rework after review: D1 (`name` defects warn), supervise mutant J, rebase, rerun the cases and mutants

## Acceptance Criteria

- [x] AC1 (D1): nine skills without a closed block or a `description` give nine FAIL lines; three with only a `name` defect give a `warn:` line and exit 0
- [x] AC2: nine accepted forms give neither a FAIL nor a frontmatter `warn:`, beside every shipped skill
- [x] AC3: a link and a link to a link fail by the target's mode; a folder, an untracked file, a path outside the repository and a self-link warn
- [x] AC4: a partial commit passes on its own index, the next commit fails in the hook
- [x] AC5: every new message has a case, `validate:quick passed` with shellcheck — 136 of 136 at landing; CI run 51580133801 green

## Validation

- [x] `TESTS_ONLY=... bash tests/run.sh` — new cases red on the base, green after (version before D1)
- [x] `TESTS_JOBS=4 bash scripts/validate.sh quick` — whole gate, at `8bb3605` (version before D1)
- [x] `TESTS_ONLY=... bash tests/run.sh`, `bash scripts/harness-check.sh`, shellcheck — on the rebased rework (`759eb14`)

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
- 2026-12-24 (after the reboot; load rule: no `validate.sh`, no full `tests/run.sh`): reviewed the rework diff against AC1 and AC2. The seven cases (`harness_check_skill_frontmatter`, `harness_check_hook_symlink`, `harness_check_hook_precommit`, `harness_check_hook_exec_bit`, `harness_check_packet_rules`, `harness_check_rare_messages`, `budget_non_numeric`) → 7 of 7; shellcheck 0.12.0 on `scripts/harness-check.sh` and `tests/run.sh` clean. `TESTS_TRACE=1` on the same cases: the `message trace` lines name only messages outside the frontmatter (lines 467–524) and hook (572–609) sections, as expected with `TESTS_ONLY`.
- 2026-12-24: mutants run on the working file (each applied by exact match, then restored; the intended diff compared byte for byte after the batch): J, name `warn`→`viol`, folder `warn`→`viol`, name `warn` removed, folder `warn` removed, description `viol`→`warn`, description `viol` removed, closed-block `viol`→`warn`, closed-block `viol` removed, block indicator read as a value, continuation lines ignored, BOM kept, nested key counted, quotes kept, trailing comment kept → 15 of 15 caught by `harness_check_skill_frontmatter`; J by the `nextkey` skill's missing `description` FAIL.
- 2026-12-24: committed the rework (`49ed0c5`), fetched and rebased onto `origin/main` (`c8743f3`). `docs/TEST_MATRIX.md` conflicted twice (once per commit touching the US-049 row); kept US-048 first, then US-049 with the `warns` text. The second resolution dropped the `## Evidence Rules` heading; restored and amended into the local, unpushed rework commit, now `759eb14`. HEAD: 759eb14
- 2026-12-24: on `759eb14`: the seven cases → 7 of 7, `bash scripts/harness-check.sh` → exit 0 (55 packets, no `warn:` on the shipped skills), shellcheck clean. Status stays `human_review`; the full gate is left to the orchestrator at landing. Not pushed.
- 2026-12-24 (orchestrator): a fresh supervise of the D1 rework found no defect
  (4 of 4 own mutants caught, J included). It raised one point for decision: Claude
  Code treats `description` and the frontmatter block as optional, so the FAIL level
  can turn a consumer red on a skill Claude Code would load. Decision: keep FAIL, as
  the human chose for D1 on 2026-12-24; the Design Notes already disclose it.
  Approved `human_review → merging` under the human's go-ahead to settle decisions.
  Rebased onto `4821035` (TEST_MATRIX: rows kept in id order). The full gate runs on
  this head before landing.
- 2026-12-24: Landed in `96f270b..0151936` on `origin/main`. The full gate passed on
  the head before the last rebase (136 of 136, 11m13s), `harness-check.sh` passed
  after that rebase over the docs-only `96f270b`, and CI run 51580133801 is green.
  AC5 is proven. Status merging → done.
