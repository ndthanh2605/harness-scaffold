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
# `remove` deletes nothing outside the worktree. git worktree remove follows
# NTFS junctions, so links git does not track are unlinked first, and another
# worktree inside this one is refused. Ignored files are deleted, but named.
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

# Key under branch.<story branch> in the git config: the folder being deleted.
LEFT_KEY=storyWorktreeLeft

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

# Whether $1, a branch name without story/ or a folder name, is the wanted story's.
names_story() {
  local rest="$1" epic_re='^(E[0-9]+)-(.*)$'
  if [[ "$rest" =~ $epic_re ]]; then
    if [ -n "$EPIC" ] && [ "${BASH_REMATCH[1]}" != "$EPIC" ]; then return 1; fi
    rest="${BASH_REMATCH[2]}"
  elif [ -n "$EPIC" ]; then
    return 1
  fi
  case "$rest" in "$ID"|"$ID"-*) return 0 ;; *) return 1 ;; esac
}

# The story's local branch, into BRANCH (empty if none), from the id alone.
find_branch() {
  local b found="" n=0
  while IFS= read -r b; do
    if names_story "${b#story/}"; then found="${found:+$found }$b"; n=$((n + 1)); fi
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

worktree_root() { printf '%s\n' "${STORY_WORKTREE_DIR:-$MAIN_TREE.worktrees}"; }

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
  [ "$WT" != "$MAIN_TREE" ] || fail "$BRANCH is checked out in the main working tree — switch that tree to another branch first."
  refuse_missing
  if [ -z "$WT" ]; then
    root="$(worktree_root)"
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

# Refuse while a folder of this story other than WT exists: a worktree with the
# story's name on another branch, or what a delete that failed left behind.
refuse_leftover() {
  local p name="${BRANCH#story/}"
  while IFS= read -r p; do
    if [ "$p" = "$MAIN_TREE" ] || [ "$p" = "$WT" ]; then continue; fi
    if [ -n "$BRANCH" ]; then [ "${p##*/}" = "$name" ] || continue
    else names_story "${p##*/}" || continue; fi
    fail "the story's worktree $p is not on the story branch — check out story/${p##*/} there (git checkout -b if it is gone), then run this again."
  done < <(git worktree list --porcelain | sed -n 's/^worktree //p')
  while IFS= read -r p; do
    if [ ! -e "$p" ] || [ "$p" -ef "$WT" ]; then continue; fi
    # A shared STORY_WORKTREE_DIR can hold another repository's worktree.
    if [ -e "$p/.git" ] && git -C "$p" rev-parse --git-dir >/dev/null 2>&1; then continue; fi
    fail "the folder $p is left from this story, but git has no worktree there — close programs that use it, copy out what you need, remove any link in it, delete it, then run this again."
  done < <(
    if [ -n "$BRANCH" ]; then
      git config --get "branch.$BRANCH.$LEFT_KEY" || true
      printf '%s\n' "$(worktree_root)/$name"
    else
      for p in "$(worktree_root)"/*; do
        if names_story "${p##*/}"; then printf '%s\n' "$p"; fi
      done
    fi
  )
}

# Git Bash shows a junction whose target is a volume path as a plain folder, so
# find would walk out of worktree $1 through it. Windows itself knows better.
refuse_unseen_junctions() {
  local p dir script long="\\\\?\\" ended=0
  case "$OSTYPE" in msys*|cygwin*) ;; *) return 0 ;; esac
  dir="$(cygpath -w "$1")"
  # The long form lifts the 260-character limit; a network path has another one.
  case "$dir" in "\\\\"*) long="" ;; esac
  IFS= read -r -d '' script <<'PS' || true
$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
$todo = New-Object Collections.Stack
$todo.Push((New-Object IO.DirectoryInfo $env:STORY_DIR))
while ($todo.Count) {
  foreach ($d in $todo.Pop().EnumerateDirectories()) {
    if (-not ($d.Attributes -band [IO.FileAttributes]::ReparsePoint)) { $todo.Push($d) }
    elseif ($d.LinkType) { $d.FullName }
  }
}
"end"
PS
  while IFS= read -r p; do
    p="${p%$'\r'}"
    if [ "$p" = end ]; then ended=1; continue; fi
    p="${p#"$long"}"
    [ -L "$p" ] || fail "$p is a junction this script cannot unlink — remove it (the folder it points to stays): cmd //c rmdir '$p'"
  done < <(STORY_DIR="$long$dir" powershell.exe -NoProfile -NonInteractive -Command "$script")
  [ "$ended" -eq 1 ] || fail "could not list the junctions in $1 with powershell.exe, so it is not safe to delete — fix the error above and run this again."
}

# The links in worktree $1 that git does not track, into LINKS. Refuses when one
# stands in for a tracked folder, or when another worktree, of any repository,
# is inside. Both streams end with an empty record, so a failure cannot pass for
# a short list.
find_links() {
  local p t i n line ended=0 magic=literal
  LINKS=()
  while IFS= read -r -d '' p; do
    if [ -z "$p" ]; then ended=1
    elif [ -L "$p" ]; then LINKS+=("${p#"$1"/}")
    elif [ "$p" != "$1/.git" ]; then
      line="$(cat "$p")" || fail "cannot read $p."
      case "$line" in
        'gitdir: '*/worktrees/*) fail "another worktree is inside $1: ${p%/.git} — move it out first: git worktree move '${p%/.git}' <new path>" ;;
      esac
    fi
  done < <(find "$1" \( -type l -o -type f -name .git \) -print0 && printf '\0')
  [ "$ended" -eq 1 ] || fail "could not search all of $1 for links, so it is not safe to delete — fix the error above and run this again."
  n="${#LINKS[@]}"
  [ "$n" -gt 0 ] || return 0
  ended=0
  if [ "$(git config --bool core.ignorecase || true)" = true ]; then magic=literal,icase; fi
  while IFS= read -r -d '' t; do
    if [ -z "$t" ]; then ended=1; continue; fi
    for ((i = 0; i < n; i++)); do
      if [ "${LINKS[i]:-}" = "$t" ]; then unset 'LINKS[i]'; continue 2; fi
    done
    fail "a link in $1 stands in for a folder git tracks ($t is behind it) — remove the link, then run: git checkout -- '$t'"
  done < <(printf ":($magic)%s\0" "${LINKS[@]}" | xargs -0 git -C "$1" ls-files -z -- && printf '\0')
  [ "$ended" -eq 1 ] || fail "could not compare the links in $1 with the files git tracks."
}

cmd_remove() {
  local status gitdir ignored p
  find_branch
  WT=""
  if [ -z "$BRANCH" ]; then refuse_leftover; log "skip: no story branch for $WANT, nothing to remove."; exit 0; fi
  resolve_main
  find_worktree "$BRANCH"
  refuse_missing
  refuse_leftover
  if [ -n "$WT" ]; then
    [ "$WT" != "$MAIN_TREE" ] || fail "$BRANCH is checked out in the main working tree — switch that tree to another branch first."
    [ "$WT_STATE" = ok ] || fail "HEAD in $WT is not on $BRANCH — finish or abort the rebase, or check the branch out."
    [ "$(git -C "$WT" rev-parse --show-toplevel)" != "$CALLER_TOP" ] \
      || fail "you are inside $WT — cd to $MAIN_TREE and run this again."
    status="$(git -C "$WT" status --porcelain --untracked-files=all)" \
      || fail "git status failed in $WT — fix the error above first."
    [ -z "$status" ] \
      || fail "$WT has uncommitted changes — commit or discard them first."
    find_hidden "$WT"
    [ -z "$HIDDEN" ] || fail "git status hides changes to $HIDDEN in $WT — run: git update-index --no-skip-worktree --no-assume-unchanged '$HIDDEN', then check it."
    if git -C "$WT" rev-parse --verify --quiet MERGE_AUTOSTASH >/dev/null; then
      fail "an unfinished merge in $WT holds uncommitted changes in its autostash — finish it, or run: git merge --abort"
    fi
  fi
  git merge-base --is-ancestor "refs/heads/$BRANCH" "$MAIN" \
    || fail "$BRANCH has commits that are not on $MAIN — land them first (harness-git-push), or delete the branch yourself to abandon them."
  if [ -n "$WT" ]; then
    # What git worktree remove refuses, refused here before anything is unlinked.
    gitdir="$(git -C "$WT" rev-parse --absolute-git-dir)"
    [ ! -e "$gitdir/locked" ] || fail "$WT is locked — run: git worktree unlock '$WT'"
    if [ -n "$(ls -A "$gitdir/modules" 2>/dev/null || true)" ] || git -C "$WT" ls-files -s | grep '^160000 ' >/dev/null; then
      fail "$WT has submodules, and git does not remove such a worktree — ask the human how to proceed."
    fi
    [ ! -L "$WT" ] || fail "$WT is a link — move the worktree back to that path, or run: git worktree repair <real path>"
    refuse_unseen_junctions "$WT"
    find_links "$WT"
    ignored="$(git -C "$WT" -c core.quotePath=false status --porcelain --ignored --untracked-files=normal \
      | sed 's/^!! /ignored: /')" \
      || fail "git status failed in $WT — fix the error above first."
    # Every check has passed. Note the folder on the branch first (deleting the
    # branch drops the note), so that a delete cut short is not forgotten.
    git config "branch.$BRANCH.$LEFT_KEY" "$WT" || fail "could not write to the git config; run this again."
    [ -z "$ignored" ] || log "$ignored"
    if [ "${#LINKS[@]}" -gt 0 ]; then
      log "unlinking ${#LINKS[@]} link(s); the folders they point to stay."
      for p in "${LINKS[@]}"; do printf '%s\0' "$WT/$p"; done | xargs -0 rm -f -- \
        || fail "could not unlink every link in $WT — close programs that use the folder and run this again."
    fi
    if ! git worktree remove "$WT" || [ -e "$WT" ]; then
      fail "git could not delete all of $WT — close programs that use the folder and run this again; it says what to do if a part is left."
    fi
  fi
  git branch -q -D "$BRANCH" || fail "could not delete $BRANCH."
  log "removed: ${WT:-no worktree}, branch $BRANCH"
}

"cmd_$CMD"
