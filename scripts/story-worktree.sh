#!/usr/bin/env bash
#
# story-worktree.sh — one git worktree per story, on the story's own branch.
#
# Usage: story-worktree.sh start <ID>    create (or report) the story's worktree
#        story-worktree.sh path <ID>     print the worktree path; exit 1 if none
#        story-worktree.sh remove <ID>   delete the worktree and its landed branch
#
# <ID> is US-007, or E07-US-007 when the id repeats across epics. The branch is
# story/<ID>-<slug>, or story/<epic>-<ID>-<slug> for a packet in an epic: the
# names .harness/deviation-scan reads the active story from.
#
# `start` branches from the main branch and needs the packet to be there, so
# commit and push the packet first. `remove` refuses when the worktree has
# uncommitted changes, when the branch has a commit that is not on the
# remote main branch, when run from inside the worktree, and whenever it cannot
# tell (folder missing, HEAD not on the story branch, hidden changes).
#
# Env overrides:
#   STORY_WORKTREE_DIR=<abs dir>  parent of the worktrees
#                                 (default: <repo>.worktrees next to the repo)
#   DEVIATION_MAIN=<git ref>      force the main branch (as in deviation-scan);
#                                 with an origin it must be a remote ref
#
# Exit 0 done, 1 refused (the message names the fix), 2 wrong usage.
#
set -euo pipefail

log()  { printf '%s\n' "$*"; }
fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }
usage() {
  printf 'usage: story-worktree.sh start|path|remove <ID>   (US-007 or E07-US-007)\n' >&2
  exit 2
}

[ "$#" -eq 2 ] || usage
CMD="$1" WANT="$2"
case "$CMD" in start|path|remove) ;; *) usage ;; esac

re='^((E[0-9]+)-)?([A-Za-z]+-[0-9]+)$'
[[ "$WANT" =~ $re ]] || fail "ID '$WANT' should look like US-007 or E07-US-007"
EPIC="${BASH_REMATCH[2]}" ID="${BASH_REMATCH[3]}"

CALLER_TOP="$(git rev-parse --show-toplevel 2>/dev/null || true)"
cd "$(dirname "$0")/.."
# The first entry is always the main working tree. Work from there, so every
# linked worktree gives the same answers.
MAIN_TREE="$(git worktree list --porcelain | sed -n '1s/^worktree //p')"
cd "$MAIN_TREE"

HAS_ORIGIN=0
if git remote get-url origin >/dev/null 2>&1; then HAS_ORIGIN=1; fi

# With an origin, only its refs count: a commit on local main is not landed.
main_ref() {
  local r refs="main master"
  if [ -n "${DEVIATION_MAIN:-}" ]; then printf '%s\n' "$DEVIATION_MAIN"; return; fi
  if [ "$HAS_ORIGIN" -eq 1 ]; then
    refs="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true) origin/main origin/master"
  fi
  for r in $refs; do
    if git rev-parse --verify --quiet "${r}^{commit}" >/dev/null; then printf '%s\n' "$r"; return; fi
  done
}

# Refresh the remote refs and set MAIN.
resolve_main() {
  if [ "$HAS_ORIGIN" -eq 1 ] && ! git fetch -q origin; then
    log "warn: git fetch failed; using the last fetched state of origin."
  fi
  MAIN="$(main_ref)"
  [ -n "$MAIN" ] || fail "no main branch found on the remote or locally — run: git remote set-head origin -a (or set DEVIATION_MAIN, e.g. origin/trunk)."
  git rev-parse --verify --quiet "${MAIN}^{commit}" >/dev/null \
    || fail "DEVIATION_MAIN '$MAIN' is not a commit; set it to your main branch (e.g. origin/master)."
  if [ "$HAS_ORIGIN" -eq 1 ]; then
    case "$(git rev-parse --symbolic-full-name "$MAIN")" in
      refs/remotes/*) ;;
      *) fail "DEVIATION_MAIN '$MAIN' is not a remote branch; a story lands on the remote, so use e.g. origin/main." ;;
    esac
  fi
}

# The worktree of story branch $1, into WT (empty if none) and WT_STATE:
# ok; detached (mid-rebase, or HEAD moved off the branch); missing (git knows
# the worktree, but its folder is gone or moved).
find_worktree() {
  local want="refs/heads/$1" name="${1#story/}" line p="" gitdir f
  WT="" WT_STATE=""
  while IFS= read -r line; do
    case "$line" in
      "worktree "*) p="${line#worktree }" ;;
      "branch $want") WT="$p"; WT_STATE=ok; break ;;
      detached)
        if [ "${p##*/}" = "$name" ]; then WT="$p"; WT_STATE=detached; fi
        gitdir="$(git -C "$p" rev-parse --absolute-git-dir 2>/dev/null || true)"
        for f in "$gitdir/rebase-merge/head-name" "$gitdir/rebase-apply/head-name"; do
          if [ -f "$f" ] && [ "$(cat "$f")" = "$want" ]; then WT="$p"; WT_STATE=detached; fi
        done ;;
    esac
  done < <(git worktree list --porcelain)
  if [ -n "$WT" ] && [ ! -e "$WT/.git" ]; then WT_STATE=missing; fi
}

# Never prune here: that would also drop other worktrees whose folder is away.
refuse_missing() {
  [ "$WT_STATE" != missing ] \
    || fail "the folder $WT is missing — if it moved, run: git worktree repair <new path>; if it is gone for good, run: git worktree prune"
}

# The story's local branch, into BRANCH (empty if none), from the id alone.
find_branch() {
  local b rest epic_re='^(E[0-9]+)-(.*)$' found="" n=0
  while IFS= read -r b; do
    rest="${b#story/}"
    if [[ "$rest" =~ $epic_re ]]; then
      if [ -n "$EPIC" ] && [ "${BASH_REMATCH[1]}" != "$EPIC" ]; then continue; fi
      rest="${BASH_REMATCH[2]}"
    elif [ -n "$EPIC" ]; then
      continue
    fi
    case "$rest" in "$ID"|"$ID"-*) found="${found:+$found }$b"; n=$((n + 1)) ;; esac
  done < <(git for-each-ref --format='%(refname:short)' refs/heads/story/)
  [ "$n" -le 1 ] || fail "several branches carry $WANT: $found — name the epic (E07-$ID), or delete the stale branch."
  BRANCH="$found"
}

# The name of the story's packet on MAIN, into NAME: <ID>-<slug>, with the epic
# in front for a packet in an epic folder.
find_packet() {
  local p name epic epic_re='^docs/stories/epics/(E[0-9]+)-' found="" n=0
  while IFS= read -r p; do
    case "$p" in
      */execplan.md)   p="${p%/execplan.md}"; name="${p##*/}" ;;
      *.workpad.md)    continue ;;
      docs/stories/epics/*/*/*) continue ;;
      docs/stories/epics/*/*.md) name="${p##*/}"; name="${name%.md}" ;;
      docs/stories/*/*) continue ;;
      docs/stories/*.md) name="${p##*/}"; name="${name%.md}" ;;
      *) continue ;;
    esac
    case "$name" in "$ID"|"$ID"-*) ;; *) continue ;; esac
    epic=""
    if [[ "$p" =~ $epic_re ]]; then epic="${BASH_REMATCH[1]}"; fi
    if [ -n "$EPIC" ] && [ "$epic" != "$EPIC" ]; then continue; fi
    NAME="${epic:+$epic-}$name" NAME_EPIC="$epic"
    found="${found:+$found, }$NAME"; n=$((n + 1))
  done < <(git -c core.quotePath=false ls-tree -r --name-only "$MAIN" -- docs/stories)
  [ "$n" -gt 0 ] || fail "no packet for $WANT on $MAIN — commit the packet there and push it first."
  [ "$n" -eq 1 ] || fail "several packets carry $WANT on $MAIN: $found — use the epic-qualified id (e.g. E07-$ID)."
}

cmd_start() {
  local root path
  resolve_main
  find_packet
  EPIC="$NAME_EPIC"
  find_branch
  [ -z "$BRANCH" ] || [ "$BRANCH" = "story/$NAME" ] \
    || fail "the packet is now $NAME but the story already has a branch — run: git branch -m $BRANCH story/$NAME"
  BRANCH="story/$NAME"
  find_worktree "$BRANCH"
  refuse_missing
  if [ -z "$WT" ]; then
    root="${STORY_WORKTREE_DIR:-$MAIN_TREE.worktrees}"
    path="$root/$NAME"
    [ ! -e "$path" ] || fail "$path already exists and is not the worktree of $BRANCH — move it away, or set STORY_WORKTREE_DIR."
    mkdir -p "$root"
    # --no-track: with the main branch as upstream, a plain pull or push on the
    # story branch would act on the main branch.
    if git rev-parse --verify --quiet "refs/heads/$BRANCH" >/dev/null; then
      git worktree add -q "$path" "$BRANCH" || fail "git worktree add failed for $BRANCH at $path."
    else
      git worktree add -q --no-track -b "$BRANCH" "$path" "$MAIN" || fail "git worktree add failed for $BRANCH at $path."
    fi
    find_worktree "$BRANCH"
  fi
  log "worktree: $WT"
  log "branch: $BRANCH"
  [ "$WT_STATE" = ok ] || log "warn: HEAD there is not on $BRANCH — finish or abort the rebase, or check the branch out."
}

cmd_path() {
  WT=""
  find_branch
  if [ -n "$BRANCH" ]; then find_worktree "$BRANCH"; refuse_missing; fi
  [ -n "$WT" ] || fail "no worktree for $WANT — create it with: story-worktree.sh start $WANT"
  log "$WT"
}

# The first existing file of worktree $1 whose changes the index flags
# skip-worktree or assume-unchanged hide from git status, into HIDDEN.
find_hidden() {
  local line
  HIDDEN=""
  while IFS= read -r line; do
    case "$line" in
      [a-z]' '*|S' '*) if [ -e "$1/${line#? }" ]; then HIDDEN="${line#? }"; return; fi ;;
    esac
  done < <(git -C "$1" -c core.quotePath=false ls-files -v)
}

cmd_remove() {
  find_branch
  if [ -z "$BRANCH" ]; then log "skip: no story branch for $WANT, nothing to remove."; exit 0; fi
  resolve_main
  find_worktree "$BRANCH"
  refuse_missing
  if [ -n "$WT" ]; then
    [ "$WT" != "$MAIN_TREE" ] || fail "$BRANCH is checked out in the main working tree — switch that tree to another branch first."
    [ "$WT_STATE" = ok ] || fail "HEAD in $WT is not on $BRANCH — finish or abort the rebase, or check the branch out."
    [ "$(git -C "$WT" rev-parse --show-toplevel)" != "$CALLER_TOP" ] \
      || fail "you are inside $WT — cd to $MAIN_TREE and run this again."
    [ -z "$(git -C "$WT" status --porcelain --untracked-files=all)" ] \
      || fail "$WT has uncommitted changes — commit or discard them first."
    find_hidden "$WT"
    [ -z "$HIDDEN" ] || fail "git status hides changes to $HIDDEN in $WT — run: git update-index --no-skip-worktree --no-assume-unchanged '$HIDDEN', then check it."
  fi
  git merge-base --is-ancestor "refs/heads/$BRANCH" "$MAIN" \
    || fail "$BRANCH has commits that are not on $MAIN — land them first (harness-git-push), or delete the branch yourself to abandon them."
  if [ -n "$WT" ]; then
    git worktree remove "$WT" || fail "git worktree remove failed for $WT — close programs that use the folder and run this again."
  fi
  git branch -q -D "$BRANCH" || fail "could not delete $BRANCH."
  log "removed: ${WT:-no worktree}, branch $BRANCH"
}

"cmd_$CMD"
