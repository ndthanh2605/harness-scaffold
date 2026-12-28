---
name: harness-git-commit
description: >
  Produce a well-formed conventional commit with security checks and rationale.
  Use instead of commit-commands:commit in this project — this skill enforces
  harness-specific staging discipline, conventional commit format, required Why:
  rationale, and a post-commit verification step. Invoke whenever committing
  changes in the harness repository, on whatever branch the work is on
  (a feature branch, main, or staging).
---

# Harness Git Commit

## Goal

Stage explicitly chosen changes and commit them with a conventional commit
message that explains both what changed and why.

## Inputs

- One or more changed files
- Knowledge of the story or task being implemented
- The current branch, whichever the case calls for (a feature branch, `main`,
  or staging). This skill commits to the checked-out branch and never
  switches it.

## Steps

1. Run `git status` to review all changed files. Confirm only intended files
   will be committed. Secret-looking files are refused in step 3.

2. **Stage explicitly.** Use `git add <file>` for each intended file.
   Never use `git add -A` or `git add .` — both pick up unintended changes
   and have caused secret leaks in the past.

3. Run `git diff --staged` and review the exact changes that will be
   committed. If anything unintended is present, unstage it with
   `git restore --staged <file>` and return to step 2. Then scan the staged
   paths; a non-zero exit stops the commit, and each `FAIL:` line says how to
   fix it:

   ```bash
   bash scripts/secret-scan.sh --staged
   ```

4. **Plan-deviation self-check.** Review the staged diff for an undocumented
   workaround, a `TODO`/`FIXME`/`HACK` or suppressed warning, a new file not in
   the story's `## Declared Files`, or any other crossing of an `[INVARIANT]`. If
   one is present, do not commit it as-is: remove the workaround, declare the
   file, or follow the Plan Deviation Protocol (`docs/HARNESS.md`) to record and
   ratify the deviation in the workpad `## Deviations` first. If the project has
   enabled `.harness/deviation-scan` (L1), run it: it checks markers and
   undeclared files mechanically. Without it, this step is the agent's own
   legibility check.

5. Write the message to a temp file and lint it. The subject is
   `type(scope): summary` (types `feat`, `fix`, `docs`, `refactor`, `test`,
   `chore`), at most 72 characters, and a `Why:` line giving the reason is
   required. When the commit belongs to a story, the scope is the story ID
   (`feat(US-007): ...`; `fix(US-001,US-007): ...` for two). On a story
   branch the lint enforces it: the scope must name that branch's story,
   records-only commits included, as `<ID>` on `story/<ID>-<slug>` and as
   `<epic>-<ID>` on `story/<epic>-<ID>-<slug>` (`feat(E07-US-007): ...`). Fix the message and rerun
   until it passes; each `FAIL:` line states the rule and its fix:

   ```bash
   MSG="$(mktemp)"
   cat > "$MSG" <<'EOF'
   type(scope): summary

   Why: the reason for this change.

   🤖
   EOF
   bash scripts/commit-lint.sh --message-file "$MSG"
   ```

   The closing `🤖` line marks an agent-made commit. A named
   `Co-Authored-By` model trailer is not required. If the project or the
   agent's harness supplies its own attribution line, it may replace the `🤖`
   line.

6. Commit from the linted file:

   ```bash
   git commit -F "$MSG"
   ```

7. Run `git log -1 --oneline` to verify the commit was created correctly.

## Output

A single commit on the current branch with: type, scope, summary, `Why:`
rationale, and the `🤖` line. Only explicitly-staged files are included.

## Next

Run the `harness-git-push` skill to push the current branch.
