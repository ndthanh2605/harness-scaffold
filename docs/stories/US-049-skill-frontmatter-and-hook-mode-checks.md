# US-049 Skill Frontmatter And Hook Mode Checks

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Product Contract

`scripts/harness-check.sh`, here and in a consumer repository, reports two
defects it let through:

- A `.claude/skills/<folder>/SKILL.md` with broken or incomplete frontmatter. It
  fails when there is no closed frontmatter block or `description` is missing or
  empty. It warns when `name` is missing or other than `<folder>`.
- A rung hook that `validate.sh` could not run in a Linux checkout: it fails when
  the hook is a symlink to a file tracked without the exec bit, also when the
  check runs from a pre-commit hook of a linked worktree and the harness is in a
  subfolder.

A state the hook check cannot read is reported with a `warn:` line, never passed
in silence.

Source: `docs/HARNESS_BACKLOG.md` → "Skill Frontmatter Is Not Checked" and "Hook
Exec-Bit Check Misses a Symlinked Hook and a Pre-Commit Run".

## Relevant Product Docs

- `docs/HARNESS.md` → `### Enforcement Tiers` (L0), `## Validation Ladder`
- `.harness/README.md` (rung hooks and their exec bit)
- Agent Skills specification, https://agentskills.io/specification (`name` and
  `description` required, `name` equal to the folder)

## Acceptance Criteria

- AC1: for a `.claude/skills/<folder>/SKILL.md`, `harness-check.sh` exits 1 with
  a `FAIL:` line when there is no closed frontmatter block (line 1 is not `---`,
  or no second `---` line follows) or `description` is missing or empty. It
  prints a `warn:` line, and the exit code stays as it was, when `name` is missing
  or empty or is other than `<folder>`. Each line names the file and the fix.
- AC2: these forms give no `FAIL:` and no `warn:` line: an inline, quoted, block
  (`>`, `|`, `>-`) or indented multi-line value, a trailing comment, CRLF line
  endings, a UTF-8 BOM. Every skill this repository ships passes.
- AC3: a rung hook git tracks as a symlink is judged by the file it points to,
  through further links: tracked `100644` → `FAIL:` naming that file and
  `git update-index --chmod=+x <file>`; `100755` → pass; a link that cannot be
  followed to a tracked file → a `warn:` line saying the bit was not checked.
- AC4: run by a real `git commit` through a pre-commit hook of a linked
  worktree, with the harness in a subfolder, the check finds the hooks and fails
  on one without the bit, and it reads the index of the commit in progress (the
  temporary index of a partial commit).
- AC5: every new message has a `tests/run.sh` case (the US-043 message trace
  stays clean), and `validate.sh quick` passes with shellcheck.

## Design Notes

- Commands: `scripts/harness-check.sh` (also the base of `validate.sh quick`).
- Domain rules:
  - The frontmatter rule has two levels (workpad D1). The Agent Skills
    specification requires `name` and `description`, `name` equal to the folder.
    Claude Code treats both as optional, lets `name` differ from the folder, and
    loads a skill whose YAML does not parse with no fields set
    (https://code.claude.com/docs/en/skills). A missing block or `description`
    fails, because the agent cannot tell when to use the skill. A `name` defect,
    which Claude Code accepts, warns, so a consumer's own working skill does not
    turn the gate red.
  - Frontmatter is read line by line with bash builtins. There is no YAML parser,
    because that would be a new dependency, so other YAML errors (a stray colon,
    bad indentation) are not detected. `name` must be on the line of its key.
  - Scope is `.claude/skills/*/SKILL.md`, symlinked skill folders and the
    project's own skills included. `global-skills/` is not checked.
  - For the hook check's git calls only, `GIT_DIR` and `GIT_WORK_TREE` are unset,
    and only when git finds a repository from the harness root without them.
    `GIT_INDEX_FILE` stays.
  - A symlink's target is read from its blob in the index, so the result does not
    depend on `core.symlinks` or on the working tree.
- UI surfaces: none.

## Invariants & Flex

- `[INVARIANT]` No new dependency; the exit codes and the existing messages of
  `harness-check.sh` stay as they are.
- `[INVARIANT]` The hook check reads the index of the commit in progress.
- `[INVARIANT]` A hook state git cannot read is a `warn:`, neither a silent pass
  nor a new failure.
- `[INVARIANT]` The AC4 proof is a real `git commit` in a linked worktree, not a
  hand-set environment.
- `[FLEX]` How the frontmatter and the link are parsed, helper names, where the
  checks sit in the script.

## Declared Files

```files
scripts/harness-check.sh
tests/run.sh
docs/HARNESS.md
scripts/README.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
docs/stories/US-049-skill-frontmatter-and-hook-mode-checks.md
docs/stories/US-049-skill-frontmatter-and-hook-mode-checks.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | `tests/run.sh` cases `harness_check_skill_frontmatter`, `harness_check_hook_symlink`, `harness_check_hook_precommit`, each red before the change; mutations of the new rules caught |
| Integration | `TESTS_JOBS=4 bash scripts/validate.sh quick` green with shellcheck on Git Bash, message trace clean |
| E2E | The AC4 case: `git commit` through a real pre-commit hook in a linked worktree |
| Platform | The new cases also run on Linux (real symlinks, BSD/GNU `env -u`); Linux CI (`quick.yml`) on the pushed range, after the push |
| Release | |
| Model/Property | |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- A planned interface, signature, dependency, or data model does not work as
  specified and must change.
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.
- The only way to make something pass is a workaround, `TODO`/`FIXME`/`HACK`,
  or a suppressed warning / type error.
- An architecture constraint must be bent.

## Harness Delta

Two new L0 rules in `harness-check.sh`, and `docs/HARNESS.md` and
`scripts/README.md` name them. `warn()` is now defined beside `viol()`. A
consumer goes red after an update until fixed when a skill of its own has no
closed frontmatter block or no `description`, or when a rung hook links to a file
without the exec bit. A skill without `name`, or with a `name` other than its
folder, only warns.

## Workpad

Execution state lives in `docs/stories/US-049-skill-frontmatter-and-hook-mode-checks.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- D1 rework, rebased onto `origin/main` (`c8743f3`), head `759eb14`, Git Bash: `TESTS_JOBS=2 TESTS_ONLY="harness_check_skill_frontmatter harness_check_hook_symlink harness_check_hook_precommit harness_check_hook_exec_bit harness_check_packet_rules harness_check_rare_messages budget_non_numeric" bash tests/run.sh` → `all 7 case(s) passed.` (also before the rebase); `bash scripts/harness-check.sh` → exit 0, 55 packets, no `warn:` on the shipped skills; `shellcheck scripts/harness-check.sh tests/run.sh` (0.12.0) clean. With `TESTS_TRACE=1` before the rebase, no `message trace` line named a frontmatter or hook line of `harness-check.sh` (lines of other messages are expected with `TESTS_ONLY`).
- D1 mutants of `harness-check.sh`, each applied to the working file, checked by exact match, run against `harness_check_skill_frontmatter` and restored (the intended diff compared byte for byte afterwards): J the `key=""` reset removed; the missing-`name` `warn` turned into `viol`; the folder `warn` turned into `viol`; either `warn` removed; the `description` `viol` turned into `warn` or removed; the closed-block `viol` turned into `warn` or removed; block indicator read as a value; continuation lines ignored; BOM kept; nested key counted; quotes kept; trailing comment kept → 15 of 15 caught, J by the `nextkey` skill. The full gate on this head is left to the orchestrator at landing (load rule after the reboot).
- The lines below prove the version before D1, at `8bb3605`, where every frontmatter defect failed.
- Red on the base (`17907d0`, gate unchanged): `TESTS_ONLY="harness_check_skill_frontmatter harness_check_hook_symlink harness_check_hook_precommit" bash tests/run.sh` → 3 of 3 failed, each with `harness-check passed` (exit 0) where 1 was expected.
- Green: the same three and `harness_check_hook_exec_bit` → 4 of 4.
- Mutants of `harness-check.sh`, each on a copy and checked applied: `GIT_DIR` kept; `GIT_INDEX_FILE` dropped too (the partial commit then fails); link not followed; one hop only; no warning; no exclude for a folder target; unclosed block passes; each of the `name`, `description` and folder rules removed; block indicator read as a value; continuation lines ignored; BOM kept; nested key counted; quotes kept. 15 of these were caught. The sixteenth, removing the CR strip, survived: the line was redundant and was deleted.
- `TESTS_JOBS=4 bash scripts/validate.sh quick` on Git Bash at `8bb3605`, shellcheck 0.12.0: `shellcheck: shell gates clean`, `tests/run.sh: all 136 case(s) passed.`, no `message trace` line, `=== validate:quick passed ===` (exit 0, 2403 s with other suites running on the machine).
- `bash .harness/deviation-scan.example`: clean.
- Linux, WSL Debian (bash 5.2.37, git 2.47.3), a copy of the tree: the four cases above and `harness_check_packet_rules` → 5 of 5. A real working-tree symlink `.harness/quick -> ../tools/q.sh` with `q.sh` tracked `100644` made `harness-check.sh` print the new `FAIL:` line and `validate.sh quick` fail.
- Not covered: macOS; Linux CI, which runs only after a push; YAML errors other than the listed ones; a `.harness/` folder that is itself a symlink (git lists nothing under it, as before this story).
- Landed: pushed `96f270b..0151936` to `origin/main` on 2026-12-24.
  `validate.sh quick` passed on the head before the last rebase (136 of 136 cases,
  11m13s); `harness-check.sh` passed after the rebase over the docs-only `96f270b`.
  CI run 51580133801 on `ubuntu-latest` green (50 s).
