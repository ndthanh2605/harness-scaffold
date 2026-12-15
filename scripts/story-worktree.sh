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
# uncommitted changes, when the branch has a commit that is not on the main
# branch, and when run from inside the worktree.
#
# Env overrides:
#   STORY_WORKTREE_DIR=<abs dir>  parent of the worktrees
#                                 (default: <repo>.worktrees next to the repo)
#   DEVIATION_MAIN=<git ref>      force the main branch (as in deviation-scan)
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

# Remote refs come before local ones: only a commit on the remote is landed.
main_ref() {
  local r
  if [ -n "${DEVIATION_MAIN:-}" ]; then printf '%s\n' "$DEVIATION_MAIN"; return; fi
  r="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)"
  for r in $r origin/main origin/master main master; do
    if git rev-parse --verify --quiet "${r}^{commit}" >/dev/null; then printf '%s\n' "$r"; return; fi
  done
}

# Refresh the remote refs and set MAIN.
resolve_main() {
  if [ "$HAS_ORIGIN" -eq 1 ] && ! git fetch -q origin; then
    log "warn: git fetch failed; using the last fetched state of origin."
  fi
  MAIN="$(main_ref)"
  [ -n "$MAIN" ] || fail "no main branch found; set DEVIATION_MAIN (e.g. origin/trunk)."
  git rev-parse --verify --quiet "${MAIN}^{commit}" >/dev/null \
    || fail "DEVIATION_MAIN '$MAIN' is not a commit; set it to your main branch (e.g. origin/master)."
}

# The path of the worktree that has branch $1 checked out; empty if none.
worktree_of() {
  git worktree list --porcelain | awk -v want="branch refs/heads/$1" '
    /^worktree / { path = substr($0, 10) }
    $0 == want   { print path; exit }'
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
      docs/stories/epics/*/*.md | docs/stories/*.md) name="${p##*/}"; name="${name%.md}" ;;
      *) continue ;;
    esac
    case "$name" in "$ID"|"$ID"-*) ;; *) continue ;; esac
    epic=""
    if [[ "$p" =~ $epic_re ]]; then epic="${BASH_REMATCH[1]}"; fi
    if [ -n "$EPIC" ] && [ "$epic" != "$EPIC" ]; then continue; fi
    NAME="${epic:+$epic-}$name"
    found="${found:+$found, }$NAME"; n=$((n + 1))
  done < <(git ls-tree -r --name-only "$MAIN" -- docs/stories)
  [ "$n" -gt 0 ] || fail "no packet for $WANT on $MAIN — commit the packet there and push it first."
  [ "$n" -eq 1 ] || fail "several packets carry $WANT on $MAIN: $found — use the epic-qualified id (e.g. E07-$ID)."
}

cmd_start() {
  local root path
  resolve_main
  find_packet
  BRANCH="story/$NAME"
  git worktree prune
  path="$(worktree_of "$BRANCH")"
  if [ -z "$path" ]; then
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
    path="$(worktree_of "$BRANCH")"
  fi
  log "worktree: $path"
  log "branch: $BRANCH"
}

cmd_path() {
  local path=""
  find_branch
  if [ -n "$BRANCH" ]; then path="$(worktree_of "$BRANCH")"; fi
  [ -n "$path" ] || fail "no worktree for $WANT — create it with: story-worktree.sh start $WANT"
  log "$path"
}

cmd_remove() {
  local path
  find_branch
  if [ -z "$BRANCH" ]; then log "skip: no story branch for $WANT, nothing to remove."; exit 0; fi
  resolve_main
  git worktree prune
  path="$(worktree_of "$BRANCH")"
  if [ -n "$path" ]; then
    [ "$path" != "$MAIN_TREE" ] || fail "$BRANCH is checked out in the main working tree — switch that tree to another branch first."
    [ "$(git -C "$path" rev-parse --show-toplevel)" != "$CALLER_TOP" ] \
      || fail "you are inside $path — cd to $MAIN_TREE and run this again."
    [ -z "$(git -C "$path" status --porcelain)" ] \
      || fail "$path has uncommitted changes — commit or discard them first."
  fi
  git merge-base --is-ancestor "refs/heads/$BRANCH" "$MAIN" \
    || fail "$BRANCH has commits that are not on $MAIN — land them first (harness-git-push), or delete the branch yourself to abandon them."
  if [ -n "$path" ]; then
    git worktree remove "$path" || fail "git worktree remove failed for $path — close programs that use the folder and run this again."
  fi
  git branch -q -D "$BRANCH" || fail "could not delete $BRANCH."
  log "removed: ${path:-no worktree}, branch $BRANCH"
}

"cmd_$CMD"
