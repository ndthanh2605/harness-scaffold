---
name: harness-git-pull
description: >
  Sync the current branch with its upstream (and, on a non-default branch,
  with the remote default branch) before editing, and record the result in
  the story workpad sibling. Use instead of a plain git pull in this project
  — this skill includes conflict resolution guidance and writes the sync
  result (including HEAD SHA) to the workpad Notes section as required by the
  harness. Invoke before starting or continuing any implementation work.
---

# Harness Git Pull

## Goal

Bring the current branch up to date before starting or continuing work,
whichever branch the case uses (a feature branch, `main`, or staging).
Record the sync result in the story workpad sibling.

## Inputs

- A checked-out branch (may be behind its upstream).
- The story workpad sibling (`docs/stories/<ID>-<slug>.workpad.md` for
  Normal-lane stories, `docs/stories/<ID>-<slug>/workpad.md` inside the folder
  for High-Risk; `scripts/new-story.sh` creates it with the packet), or none
  for tiny-lane work.

## Steps

1. Fetch the latest remote state without changing the working tree, and
   find the remote default branch:

   ```bash
   git fetch origin
   DEFAULT="$(git symbolic-ref --short refs/remotes/origin/HEAD)"   # e.g. origin/main
   ```

   If `refs/remotes/origin/HEAD` is missing, run `git remote set-head origin -a`
   once.

2. **Sync with the upstream.** A branch that has never been pushed has no
   upstream, so this step does nothing for it:

   ```bash
   if git rev-parse --abbrev-ref @{u} >/dev/null 2>&1; then
     git log --oneline HEAD..@{u}
     git pull --ff-only
   fi
   ```

   If `--ff-only` fails because local commits have diverged, rebase them
   onto the upstream: `git rebase @{u}`. Do not merge the upstream into its
   own branch, because that creates merge commits on a shared branch.

3. **On a branch other than the default**, also integrate the remote default
   branch so the work does not drift:

   ```bash
   git log --oneline HEAD.."$DEFAULT"
   git merge "$DEFAULT"
   ```

   On a `story/*` branch, rebase instead of merging (`git rebase "$DEFAULT"`):
   it lands on the default branch as a fast-forward, and nobody else has it,
   because it is not pushed before `merging`. In PR mode (`.harness/git-mode`
   holds `pr`), once the branch is pushed or its pull request is open, merge
   the default branch in as above and never rebase (`harness-git-push` → PR
   Mode, step 6).

   On any other branch, merge is the default convention. Use `git rebase "$DEFAULT"` instead of the
   merge only when the project uses rebase (`git config pull.rebase`) and the
   branch is not shared.

   If both logs are empty, the branch is already up to date.

4. If conflicts appear:

   - Run `git status` to list conflicted files.
   - Open each conflicted file and resolve it explicitly. Do not blindly
     accept `--ours` or `--theirs` without understanding what each side does.
   - Run `git add <resolved-file>` for each resolved file.
   - Run `git merge --continue` (or `git rebase --continue`).

5. Get the resulting HEAD short SHA:

   ```bash
   git rev-parse --short HEAD
   ```

6. Record the result:
   - **Normal / high-risk lane:** in the **workpad sibling** Notes section:

     ```
     YYYY-MM-DD: Synced <branch> with <upstream>[ and <default>]. Result: clean | conflicts-resolved. HEAD: <short-sha>
     ```

     Do not edit the story packet for sync notes — keep the packet a stable
     contract.
   - **Tiny lane** (no workpad): state the same line in the final response.

## Output

The current branch is up to date with its upstream and, off the default
branch, with the remote default branch. The sync result and HEAD SHA are
recorded.

## Related Skills

- `harness-git-push`: run this skill when push is rejected due to non-fast-forward.
- `harness-git-commit`: run after pull to commit any conflict-resolution changes.
