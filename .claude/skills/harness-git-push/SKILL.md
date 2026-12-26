---
name: harness-git-push
description: >
  Push the current branch to origin after the validation gate and a
  pre-push secret scan, and record the pushed range as evidence. Use instead
  of commit-commands:commit-push-pr in this project — no PR is created
  (review happens in chat), except in PR mode (.harness/git-mode holds pr),
  where it pushes the story branch and opens a pull request that the host
  merges. Invoke after committing to push work.
---

# Harness Git Push

## Goal

Push the current branch to origin, whichever branch the case uses (a
feature branch, `main`, or staging; `docs/HARNESS.md` → `### State Machine`
describes the default flow), and record what was pushed.

First read `.harness/git-mode`. No file, or `ff`: follow the steps below. `pr`:
follow `## PR Mode` instead. Any other value: stop and ask the human which of
the two the repository uses.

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
   It is equivalent only if it skips no check the quick rung runs here (a run
   that prints `skipped` is not), or if those instructions name where the
   skipped checks run. The instructions must also name where the full
   `bash scripts/validate.sh quick` still runs (for example once per phase, and
   in CI). Without all of that, run the block above as written.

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
   (`merging`), or the auto-lane checks stood in for that approval
   (`docs/HARNESS.md` → Auto lane), and push to the default branch, not to the story branch:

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

## PR Mode

The main branch is protected: nothing is pushed to it, and the story lands by a
pull request that the host merges (`docs/HARNESS.md` → `### State Machine`,
**Git mode**). Run this at `in_progress → human_review`, once the story is
ready for review:

1. **Close-out commit** (`harness-git-commit`), first: set the packet's
   `## Status` to `done`; complete `## Evidence` with the validation results
   and the line
   `Landed: by the merge of the pull request from story/<ID>-<slug>.`;
   update the story's `docs/TEST_MATRIX.md` row; close any backlog or roadmap
   item the story finishes. The merge carries them all to the main branch at
   once, so it never reads `done` before the story lands. Until the merge, the
   pull request's state is the story's state.

2. Run `harness-supervise` on the story branch, after the close-out, so its
   report covers the Evidence. Fix what it finds in new commits (update the
   close-out's Evidence if the proof changed) and run it again. An auto-lane
   story then runs its other checks and makes its records commit
   (`docs/HARNESS.md` → Auto lane).

3. Run steps 1 to 4 above: clean tree, gate, range, secret scan. Before the
   first push the range is against the remote default branch.

4. Push the story branch itself, never the main branch:

   ```bash
   git push -u origin HEAD
   ```

   Never add `--force`. If the push is rejected, someone else pushed to the
   branch: merge it (`git pull --no-rebase`), then return to step 3.

5. Open the pull request, unless one is already OPEN for the branch. If the
   branch's last pull request was closed without a merge, stop and ask the
   human (step 7): a closed pull request may be their rejection, so open a new
   one only when they ask for it:

   ```bash
   DEFAULT="$(git symbolic-ref --short refs/remotes/origin/HEAD)"   # e.g. origin/main
   STATE="$(gh pr view --json state --jq .state 2>/dev/null || true)"
   case "$STATE" in
     OPEN) gh pr view --json url --jq .url ;;
     CLOSED) echo "the last pull request was closed without a merge: ask the human" ;;
     *) gh pr create --base "${DEFAULT#origin/}" --title "<type>(<ID>): <summary>" --body-file <file> ;;
   esac
   ```

   The body holds the story ID and packet path, your summary of the change,
   and the `harness-supervise` report in full; for an auto-lane story, also the
   `harness-gardener diff` report. Without `gh`, or when it fails,
   print the branch name and the body, and ask the human to open the pull
   request. Give its URL (or the branch) in the final response; the pull
   request is the record of the push, so nothing more is committed for it.

6. **Rework** (changes requested on the pull request): commit the fixes on the
   same branch, keep the close-out of step 1 (update Evidence if the proof
   changed), run steps 3 and 4 again, and answer on the pull request. To take
   in a newer main branch, fetch and merge it (`git fetch origin`, then
   `git merge "$DEFAULT"`, with `DEFAULT` set as in step 5); never rebase a
   pushed story branch, which would need a force push. This replaces the
   rebase that `harness-git-pull` step 3 does on a story branch.

7. **Never merge.** Do not merge, approve, or turn on auto-merge for the pull
   request; the host merges it after the review and its required checks
   (`merging → done`). After the merge, remove the worktree
   (`harness-git-worktree`, Remove). A pull request closed without a merge:
   tell the human; nothing reached the main branch.

## Output

The current branch is pushed to `origin/<branch>` after a green gate, and
the pushed range is recorded. No PR is created or required, except in PR mode:
the story branch is pushed and its pull request is open for the host to merge.

## Related Skills

- `harness-git-pull`: run this first if push is rejected (non-fast-forward).
- `harness-git-worktree`: remove the worktree once its story is `done`.
- `harness-git-commit`: run before this skill, to produce the commit(s) being pushed.
