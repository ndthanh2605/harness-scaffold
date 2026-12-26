---
name: harness-git-push
description: >
  Push the current branch to origin after the validation gate and a
  pre-push secret scan, and record the pushed range as evidence. Use instead
  of commit-commands:commit-push-pr in this project — no PR is created
  (review happens in chat). Invoke after committing to push work.
---

# Harness Git Push

## Goal

Push the current branch to origin, whichever branch the case uses (a
feature branch, `main`, or staging; `docs/HARNESS.md` → `### State Machine`
describes the default flow), and record what was pushed.

## Inputs

- One or more commits, ready to push.
- The story packet path, or none for tiny-lane work.

## Steps

1. Run `git status` — confirm the working tree is clean (no untracked or
   modified files that should have been committed).

2. **Gate.** Run the validation gate. A non-zero exit stops the push: fix,
   commit, and return to step 1.

   ```bash
   bash scripts/validate.sh quick
   if [ -e .harness/deviation-scan ]; then bash .harness/deviation-scan; fi
   ```

   If the repository's own instructions (its `CLAUDE.md` or roadmap) name a
   faster equivalent of the quick rung for this machine, such as the same rung
   run inside WSL on Windows, that command may replace the first line. It must
   run the same rung and fail closed: a rung that never started is not a pass.
   The full `bash scripts/validate.sh quick` then still runs where those
   instructions say (for example once per phase, and in CI). Without such an
   instruction, run the block above as written.

3. **Find the range.** Compare against the branch's upstream, or against the
   remote default branch when the branch has never been pushed:

   ```bash
   git fetch origin
   BASE="$(git rev-parse --abbrev-ref --symbolic-full-name @{u} 2>/dev/null \
     || git symbolic-ref --short refs/remotes/origin/HEAD)"
   echo "BASE=$BASE"
   git log --oneline "$BASE..HEAD"
   ```

   An empty `BASE` (no upstream and no `refs/remotes/origin/HEAD`) makes the
   step 4 scan fail closed; run `git remote set-head origin -a` and repeat
   this step. Every listed commit is pushed, including commits made by other
   agent sessions on this branch. That is accepted. Do not stop for it, but record
   the whole range in step 6.

4. Scan the paths about to be pushed:

   ```bash
   bash scripts/secret-scan.sh "$BASE..HEAD"
   ```

   Exit 0 passes. Exit 1 lists each matching file with its fix: remove or
   `.gitignore` it, re-commit, then return to step 1. Exit 2 means the range
   is empty or does not resolve: fix the range in step 3.

5. Push the current branch:

   ```bash
   git push origin HEAD          # branch already has an upstream
   git push -u origin HEAD       # first push of a new branch
   ```

   On a `story/*` branch, push only after the human approved the story
   (`merging`), and push to the default branch, not to the story branch:

   ```bash
   DEFAULT="$(git symbolic-ref --short refs/remotes/origin/HEAD)"   # e.g. origin/main
   git push origin "HEAD:${DEFAULT#origin/}"
   ```

   Never add `--force`: git accepts this push only as a fast-forward.

   If rejected (non-fast-forward): stop and run the `harness-git-pull` skill
   to sync first, then return to step 1 of this skill.

6. Record the pushed range:
   - **Normal / high-risk lane:** in the story packet `## Evidence`:

     ```
     Pushed: <base-sha>..<head-sha> to origin/<branch> on YYYY-MM-DD.
     ```

     Name any commits in the range that came from another session.
   - **Tiny lane** (no story packet): state the same line in the final
     response.

## Output

The current branch is pushed to `origin/<branch>` after a green gate, and
the pushed range is recorded. No PR is created or required.

## Related Skills

- `harness-git-pull`: run this first if push is rejected (non-fast-forward).
- `harness-git-worktree`: remove the worktree once its story is `done`.
- `harness-git-commit`: run before this skill, to produce the commit(s) being pushed.
