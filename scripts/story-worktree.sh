#!/usr/bin/env bash
#
# story-worktree.sh — one git worktree per story, on the story's own branch.
#
# Usage: story-worktree.sh start <ID>    create (or report) the story's worktree
#        story-worktree.sh start <ID> <slug>   the same in PR mode, before the
#                                        packet exists (it names the branch)
#        story-worktree.sh path <ID>     print the worktree path; exit 1 if none
#        story-worktree.sh remove <ID>   delete the worktree and its landed branch
#
# <ID> is US-007; E07-US-007 when the id repeats across epics; top-US-007 for
# the packet outside docs/stories/epics/ when epic packets share its id. The
# branch is story/<ID>-<slug>, or story/<epic>-<ID>-<slug> for a packet in an
# epic: the names .harness/deviation-scan reads the active story from.
#
# `start` branches from the main branch and needs the packet to be there, so
# commit and push the packet first. It warns when origin/HEAD is unset or is not
# the remote's default branch. `remove` refuses when the worktree has
# uncommitted changes, when the branch has a commit that is not on the
# remote main branch, when run from inside the worktree, and whenever it cannot
# tell (folder missing, HEAD not on the story branch, hidden changes, the
# story's worktree moved and switched away, a bare ID that several packets
# carry). It deletes the branch only at the commit it checked.
#
# `start` also refuses while a story listed in the packet's "## Blocked By" is
# not `done` on the main branch.
#
# PR mode (.harness/git-mode holds `pr`; no file is ff, today's flow): the
# packet is written and committed on the story branch, so `start` takes the
# branch name from a packet on the main branch if there is one, else from the
# story's branch, else from <slug>; with no packet there it checks no
# "## Blocked By". The story's branch may be only on origin (pushed from
# another clone): `start` then makes the local branch tracking it. `remove`
# also takes a branch the host merged by squash or rebase, though its commits
# are not on the main branch: when each of its commits has a patch-equal one
# there (git cherry), when gh says a pull request with the branch tip as its
# head is merged, or when a commit on the main branch since the fork point
# already holds its changes (git 2.38 or later, and no merge driver set for a
# changed path). When none of these holds it refuses. Any other value in the
# file is refused.
#
# git worktree remove follows NTFS junctions, so `remove` unlinks the links git
# does not track first. It refuses another worktree inside this one, and a
# repository in a folder git tracks. Ignored files are deleted, but named. It
# refuses a folder mounted inside the worktree, and a per-worktree ref
# (refs/worktree/*) that holds a commit not on the remote main branch.
#
# Env overrides:
#   STORY_WORKTREE_DIR=<abs dir>  parent of the worktrees
#                                 (default: <repo>.worktrees next to the repo)
#   DEVIATION_MAIN=<git ref>      force the main branch (as in deviation-scan);
#                                 with an origin it must be a remote ref
#
# Exit 0 done, 1 refused (the message names the fix), 2 wrong usage.
#
# Shell conventions: scripts/README.md (bash 3.2).
set -euo pipefail

log()  { printf '%s\n' "$*"; }
fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }
usage() {
  printf 'usage: story-worktree.sh start|path|remove <ID>   (US-007, E07-US-007 or top-US-007)\n' >&2
  printf '       story-worktree.sh start <ID> <slug>   (PR mode: names the branch before the packet exists)\n' >&2
  exit 2
}

# A slug is read only by `start` in PR mode; the mode is read below.
SLUG="" HAS_SLUG=0
if [ "$#" -eq 3 ] && [ "$1" = start ]; then SLUG="$3" HAS_SLUG=1; set -- "$1" "$2"; fi
[ "$#" -eq 2 ] || usage
CMD="$1" WANT="$2"
case "$CMD" in start|path|remove) ;; *) usage ;; esac

# Splits story ID $1 into ID, EPIC (E07, or empty) and TOP (1 for top-<ID>: the
# packet outside docs/stories/epics/). QUAL is E07, top or empty. The epic and
# ID shapes here and below are lp_epic_shape and lp_id_shape of
# scripts/list-packets.sh, letter for letter: a command argument, a branch name
# and a "Blocked By" line are not listed paths.
re='^((E[0-9]+|top)-)?([A-Za-z]+-[0-9]+)$'
parse_id() {
  [[ "$1" =~ $re ]] || return 1
  QUAL="${BASH_REMATCH[2]}" ID="${BASH_REMATCH[3]}" EPIC="" TOP=""
  case "$QUAL" in top) TOP=1 ;; ?*) EPIC="$QUAL" ;; esac
}

# The git mode of the repository in folder $1, into GIT_MODE: .harness/git-mode
# holds ff or pr, with only blanks and line ends around it (and a UTF-8 BOM
# before it); no file is ff. Anything else is refused, UTF-16 by name, so a
# typo never falls back to the other flow. new-story.sh carries the same
# function, letter for letter (tests/run.sh git_mode_reader_one).
read_git_mode() {
  local f="$1/.harness/git-mode" raw="" ws=$' \t\r\n' cut
  GIT_MODE=ff
  [ -e "$f" ] || return 0
  # read stops at a NUL and then succeeds; at the end of the file it fails.
  if { IFS= read -r -d '' raw < "$f"; } 2>/dev/null; then
    fail ".harness/git-mode holds NUL bytes, so it is UTF-16 (as PowerShell 5.1 writes by default) — save it as UTF-8 or ASCII, with ff or pr in it: printf 'pr\\n' > .harness/git-mode"
  fi
  raw="${raw#$'\xef\xbb\xbf'}"
  cut="${raw%%[!"$ws"]*}"; raw="${raw#"$cut"}"
  cut="${raw##*[!"$ws"]}"; raw="${raw%"$cut"}"
  case "$raw" in
    ff|pr) GIT_MODE="$raw" ;;
    *) fail ".harness/git-mode holds '$raw' — write ff (stories land on the main branch by push) or pr (each story lands by a pull request) in it, or delete it for ff." ;;
  esac
}

# Each process is slow on Git Bash, so a git call is made where its answer is
# first needed, once: the caller's top folder in cmd_remove, origin in
# resolve_main.
CALLER_PWD="$PWD"
case "$0" in */*) CDPATH='' cd -- "${0%/*}/.." ;; *) cd .. ;; esac
read_git_mode "$PWD"
if [ "$HAS_SLUG" -eq 1 ]; then
  if [ "$GIT_MODE" != pr ] || [ -z "$SLUG" ]; then usage; fi
  [[ "$SLUG" =~ ^[a-z0-9-]+$ ]] || fail "slug '$SLUG' should be kebab-case (a-z, 0-9, -)"
fi
parse_id "$WANT" || fail "ID '$WANT' should look like US-007, E07-US-007 or top-US-007"
# The packet lister beside this script: the rule every harness script shares.
# find_packet sources it and runs its git in this folder, as the script would.
LISTER="$PWD/scripts/list-packets.sh" LISTER_ROOT="$PWD"
# Read once and again after a worktree is added. The first entry is always the
# main working tree. Work from there, so every linked worktree gives the same
# answers.
WT_LIST="$(git worktree list --porcelain)"
MAIN_TREE="${WT_LIST%%$'\n'*}"
case "$MAIN_TREE" in "worktree "*) MAIN_TREE="${MAIN_TREE#worktree }" ;; *) MAIN_TREE="" ;; esac
cd "$MAIN_TREE"
WT_ROOT="${STORY_WORKTREE_DIR:-$MAIN_TREE.worktrees}"

# Key under branch.<story branch> in the git config: the folder being deleted.
LEFT_KEY=storyWorktreeLeft

# Filled on first use (an exported variable of the same name is not trusted).
HAS_ORIGIN=0 COMMON_DIR="" LISTED_REF="" ORIGIN_OK=0

# The refs under refs/remotes/origin/, read with one git for-each-ref in place
# of a symbolic-ref and a rev-parse per name. Sets ORIGIN_REFS (one
# "<refname> <objecttype>" per line, a newline on each side), ORIGIN_HEAD (the
# ref origin/HEAD points to; empty when it is not a symbolic ref) and
# ORIGIN_OK=1. ORIGIN_OK stays 0, and the callers ask git name by name as
# before, when the answer could differ from theirs: a ref outside
# refs/remotes/origin/ that a short name origin/<x> could also mean (rev-parse
# reads refs/tags/ and refs/heads/ first), an origin/HEAD that for-each-ref does
# not list (unset, or dangling), or one that points outside refs/remotes/origin/.
read_origin_refs() {
  local out line name type sym
  ORIGIN_OK=0 ORIGIN_REFS=$'\n' ORIGIN_HEAD=""
  out="$(exec git for-each-ref --format='%(refname) %(objecttype) %(symref)' \
    refs/remotes/origin/ refs/heads/origin/ refs/tags/origin/ refs/origin/ 2>/dev/null)" || return 0
  while IFS=' ' read -r name type sym; do
    [ -n "$name" ] || continue
    case "$name" in refs/remotes/origin/*) ;; *) return 0 ;; esac
    if [ "$name" = refs/remotes/origin/HEAD ]; then ORIGIN_HEAD="$sym" line=1; fi
    ORIGIN_REFS="$ORIGIN_REFS$name $type"$'\n'
  done <<< "$out"
  [ "${line:-}" = 1 ] || return 0
  case "$ORIGIN_HEAD" in ""|refs/remotes/origin/*) ORIGIN_OK=1 ;; esac
}

# Whether origin/<x> ($1 = origin/<x>) names a commit, from ORIGIN_REFS as
# rev-parse --verify "$1^{commit}" would answer: refs/remotes/origin/<x>, else
# refs/remotes/origin/<x>/HEAD. An annotated tag is left to rev-parse (it peels).
origin_is_commit() {
  local n
  for n in "refs/remotes/$1" "refs/remotes/$1/HEAD"; do
    case "$ORIGIN_REFS" in
      *$'\n'"$n commit"$'\n'*) return 0 ;;
      *$'\n'"$n tag"$'\n'*) git rev-parse --verify --quiet "${1}^{commit}" >/dev/null; return ;;
      *$'\n'"$n "*) return 1 ;;
    esac
  done
  return 1
}

# With an origin, only its refs count: a commit on local main is not landed.
# Sets MAIN (empty when none is found); a found ref is already a commit.
main_ref() {
  local r refs="main master"
  MAIN=""
  if [ -n "${DEVIATION_MAIN:-}" ]; then MAIN="$DEVIATION_MAIN"; return; fi
  if [ "$HAS_ORIGIN" -eq 1 ]; then
    read_origin_refs
  fi
  if [ "${ORIGIN_OK:-0}" -eq 1 ]; then
    refs="${ORIGIN_HEAD:+origin/${ORIGIN_HEAD#refs/remotes/origin/}} origin/main origin/master"
    for r in $refs; do
      if origin_is_commit "$r"; then MAIN="$r"; return; fi
    done
    return
  fi
  if [ "$HAS_ORIGIN" -eq 1 ]; then
    # exec: a $( ) with a redirect otherwise costs a fork more.
    refs="$(exec git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)" || true
    refs="$refs origin/main origin/master"
  fi
  for r in $refs; do
    if git rev-parse --verify --quiet "${r}^{commit}" >/dev/null; then MAIN="$r"; return; fi
  done
}

# Refresh the remote refs and set MAIN. PR mode prunes: find_branch reads the
# story branches on origin, and one the host deleted is not the story's.
resolve_main() {
  local prune=""
  if git remote get-url origin >/dev/null 2>&1; then HAS_ORIGIN=1; fi
  if [ "$GIT_MODE" = pr ]; then prune=--prune; fi
  if [ "$HAS_ORIGIN" -eq 1 ] && ! git fetch -q $prune origin; then
    log "warn: git fetch failed; using the last fetched state of origin."
  fi
  main_ref
  [ -n "$MAIN" ] || fail "no main branch found on the remote or locally — run: git remote set-head origin -a (or set DEVIATION_MAIN, e.g. origin/trunk)."
  [ -z "${DEVIATION_MAIN:-}" ] || git rev-parse --verify --quiet "${MAIN}^{commit}" >/dev/null \
    || fail "DEVIATION_MAIN '$MAIN' is not a commit; set it to your main branch (e.g. origin/master)."
  # A MAIN read from ORIGIN_REFS is a ref under refs/remotes/origin/.
  if [ "$HAS_ORIGIN" -eq 1 ] && [ "$ORIGIN_OK" -eq 0 ]; then
    case "$(git rev-parse --symbolic-full-name "$MAIN")" in
      refs/remotes/*) ;;
      *) fail "DEVIATION_MAIN '$MAIN' is not a remote branch; a story lands on the remote, so use e.g. origin/main." ;;
    esac
  fi
}

# MAIN comes from origin/HEAD, which a fetch does not move. Say so when it is
# unset or is not the remote's default branch: MAIN may then be an old branch.
warn_origin_head() {
  local a b c head remote default=""
  if [ "$HAS_ORIGIN" -eq 0 ] || [ -n "${DEVIATION_MAIN:-}" ]; then return 0; fi
  if [ "$ORIGIN_OK" -eq 1 ]; then head="$ORIGIN_HEAD"
  else head="$(exec git symbolic-ref --quiet refs/remotes/origin/HEAD)" || true; fi
  remote="$(exec git ls-remote --symref origin HEAD 2>/dev/null)" || true
  while read -r a b c; do
    if [ "$a $c" = "ref: HEAD" ]; then default="${b#refs/heads/}"; fi
  done <<< "$remote"
  if [ -z "$head" ]; then
    log "warn: origin/HEAD is not set, so $MAIN is taken as the main branch (the remote's default: ${default:-unknown}) — run: git remote set-head origin -a"
  elif [ -n "$default" ] && [ "$head" != "refs/remotes/origin/$default" ]; then
    log "warn: origin/HEAD is ${head#refs/remotes/}, but the remote's default branch is $default — run: git remote set-head origin -a"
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
        gitdir="$(exec git -C "$p" rev-parse --absolute-git-dir 2>/dev/null)" || true
        for f in "$gitdir/rebase-merge/head-name" "$gitdir/rebase-apply/head-name"; do
          if [ -f "$f" ] && [ "$(cat "$f")" = "$want" ]; then WT="$p"; WT_STATE=detached; fi
        done ;;
    esac
  done <<< "$WT_LIST"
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
    if [ -n "$TOP" ]; then return 1; fi
    if [ -n "$EPIC" ] && [ "${BASH_REMATCH[1]}" != "$EPIC" ]; then return 1; fi
    rest="${BASH_REMATCH[2]}"
  elif [ -n "$EPIC" ]; then
    return 1
  fi
  case "$rest" in "$ID"|"$ID"-*) return 0 ;; *) return 1 ;; esac
}

# The story's local branch, into BRANCH (empty if none), from the id alone,
# and its commit into BRANCH_TIP: the commit cmd_remove checks and deletes at.
# STORY_REFS keeps the full names, for cmd_start's check of the branch. In PR
# mode, once resolve_main has fetched, a story branch only on origin counts
# too: BRANCH is then its local name and BRANCH_REMOTE is 1. BRANCH_SHOWN is
# the name for messages (origin/story/... for such a branch).
find_branch() {
  local b found="" tip="" n=0 refs remote=0 pats=refs/heads/story/ name
  if [ "$GIT_MODE" = pr ] && [ "$HAS_ORIGIN" -eq 1 ]; then pats="$pats refs/remotes/origin/story/"; fi
  # shellcheck disable=SC2086 # $pats: one or two ref prefixes, no blanks inside
  refs="$(git for-each-ref --format='%(refname) %(objectname)' $pats)" || true
  STORY_REFS=$'\n'
  # for-each-ref sorts by name: each local branch comes before origin's.
  while IFS= read -r b; do
    [ -n "$b" ] || continue
    case "$b" in
      refs/heads/*) name="${b%% *}" name="${name#refs/heads/}" STORY_REFS="$STORY_REFS${b%% *}"$'\n' ;;
      *) name="${b%% *}" name="${name#refs/remotes/origin/}"
         case "$STORY_REFS" in *$'\n'"refs/heads/$name"$'\n'*) continue ;; esac ;;
    esac
    if names_story "${name#story/}"; then
      case "$b" in refs/heads/*) found="${found:+$found }$name" remote=0 ;; *) found="${found:+$found }origin/$name" remote=1 ;; esac
      tip="${b#* }"; n=$((n + 1))
    fi
  done <<< "$refs"
  [ "$n" -le 1 ] || fail "several branches carry $WANT: $found — name the epic (E07-$ID) or top-$ID (the story outside an epic), or delete the stale branch."
  BRANCH="${found#origin/}" BRANCH_TIP="$tip" BRANCH_REMOTE="$remote" BRANCH_SHOWN="$found"
}

# How to rename story branch BRANCH to story/$1, into RENAME: a branch only on
# origin is renamed on the host (an open pull request follows the rename there).
rename_hint() {
  if [ "$BRANCH_REMOTE" -eq 1 ]; then
    RENAME="rename $BRANCH on the host, then run: git fetch --prune origin"
  else
    RENAME="git branch -m $BRANCH story/$1"
  fi
}

# The packets on MAIN, into LISTED, read once per run: check_blockers asks again
# for each blocker. A lister that defines list_packets_ref is sourced, which
# saves a bash; any other (an older copy, or none) runs as a script, as before.
list_main_packets() {
  local src=""
  if [ "${LISTED_REF:-}" = "$MAIN" ]; then return 0; fi
  { IFS= read -r -d '' src < "$LISTER"; } 2>/dev/null || true
  if [[ "$src" = *$'\nlist_packets_ref() {\n'* ]]; then
    # shellcheck source=scripts/list-packets.sh
    source "$LISTER" || return 1
    if ! list_packets_ref "$MAIN" packets "$LISTER_ROOT"; then
      printf "list-packets.sh: cannot read the tree of '%s'\n" "$MAIN" >&2   # its die
      return 1
    fi
    LISTED="${LP_LIST%$'\n'}"
  else
    LISTED="$(bash "$LISTER" --ref "$MAIN")" || return 1
  fi
  LISTED_REF="$MAIN"
}

# The name of the story's packet on MAIN, into NAME: <ID>-<slug>, with the epic
# in front for a packet in an epic folder, and its file into PACKET. Refuses
# when several packets carry the ID, and when none does unless $1 is remove.
find_packet() {
  lookup_packet "${1:-}" || fail "$FP_ERR"
}

# find_packet without the exit: on a refusal, sets FP_ERR to the message and
# returns 1, so that check_blockers can look up each blocker in this process.
lookup_packet() {
  local p src name epic epic_re='^docs/stories/epics/(E[0-9]+)-' found="" ids="" n=0
  FP_ERR=""
  if ! list_main_packets; then
    FP_ERR="could not list the story packets on $MAIN with scripts/list-packets.sh — restore it from the harness (install-harness.sh --update)."
    return 1
  fi
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    src="$p"
    case "$p" in */execplan.md) p="${p%/execplan.md}" ;; esac
    name="${p##*/}"; name="${name%.md}"
    case "$name" in "$ID"|"$ID"-*) ;; *) continue ;; esac
    epic=""
    if [[ "$p" =~ $epic_re ]]; then epic="${BASH_REMATCH[1]}"; fi
    if [ -n "$EPIC" ] && [ "$epic" != "$EPIC" ]; then continue; fi
    if [ -n "$TOP" ] && [ -n "$epic" ]; then continue; fi
    NAME="${epic:+$epic-}$name" NAME_EPIC="$epic" PACKET="$src"
    found="${found:+$found, }$NAME" ids="${ids:+$ids, }${epic:-top}-$ID"; n=$((n + 1))
  done <<< "$LISTED"
  if [ "$n" -eq 0 ] && [ "${1:-}" != remove ]; then
    FP_ERR="no packet for ${QUAL:+$QUAL-}$ID on $MAIN — commit the packet there and push it first."
  elif [ "$n" -gt 1 ] && [ -n "$QUAL" ]; then
    FP_ERR="several packets carry ${QUAL}-$ID on $MAIN: $found — rename or delete all but one there."
  elif [ "$n" -gt 1 ]; then
    FP_ERR="several packets carry $ID on $MAIN: $found — name one: $ids."
  fi
  [ -z "$FP_ERR" ]
}

# The '## Status' value of story $1 on MAIN. Call it only in $( ): find_packet
# sets globals, and a subshell of its own would cost a fork more. check_blockers
# reads every blocker's status at once (blocker_statuses) and calls this only
# when that read cannot be trusted.
status_on_main() {
  parse_id "$1"
  find_packet
  git show "$MAIN:$PACKET" | awk '
    { sub(/\r$/, "") }
    want && NF { gsub(/[[:space:]]/, ""); print; want = 0; seen = 1 }
    !seen && /^## Status/ { want = 1 }
  '
}

# The '## Status' of each blocker ($1: IDs split by blanks) on MAIN, into BL_IDS and BL_STATUS, as
# status_on_main reads it, with two processes in all: each packet is
# looked up in this process (the story's own names are put back after), then
# one git cat-file --batch reads them all and one awk takes each status. A
# blocker with no packet, or several, is refused as status_on_main refuses it.
# Returns 1 when the read cannot be trusted (git or awk failed, an object is
# missing, a status is missing); the caller then reads blocker by blocker.
blocker_statuses() {
  local b err="" names="" raw sts line
  local s_id="$ID" s_epic="$EPIC" s_top="$TOP" s_qual="$QUAL"
  local s_name="$NAME" s_name_epic="$NAME_EPIC" s_packet="$PACKET"
  BL_IDS=() BL_STATUS=()
  for b in $1; do
    parse_id "$b" || true
    if ! lookup_packet; then err="$b"; break; fi
    BL_IDS+=("$b") names="$names$MAIN:$PACKET"$'\n'
  done
  ID="$s_id" EPIC="$s_epic" TOP="$s_top" QUAL="$s_qual"
  NAME="$s_name" NAME_EPIC="$s_name_epic" PACKET="$s_packet"
  [ -z "$err" ] || fail "## Blocked By of $NAME on $MAIN lists $err (fix it there if the ID is wrong): $FP_ERR"
  # Each object is "<oid> blob <size>", its <size> bytes and a newline; the
  # lines of that body are counted off in bytes (LC_ALL=C), and $( ) may drop
  # the last newlines, so an object cut short ends at END. A line is "s" and
  # the status (it may be empty), or "m" for an object git did not find.
  raw="$(exec git cat-file --batch <<< "${names%$'\n'}")" || return 1
  sts="$(LC_ALL=C exec awk '
    function done_obj() { print "s" st; open = 0 }
    !open {
      if (NF != 3 || $2 != "blob") { print "m"; next }
      left = $3 + 1; st = ""; want = 0; seen = 0; open = 1; next
    }
    {
      left -= length($0) + 1
      sub(/\r$/, "")
      if (want && NF) { gsub(/[[:space:]]/, ""); st = $0; want = 0; seen = 1 }
      if (!seen && /^## Status/) want = 1
      if (left <= 0) done_obj()
    }
    END { if (open) done_obj() }
  ' <<< "$raw")" || return 1
  while IFS= read -r line; do
    case "$line" in s*) BL_STATUS+=("${line#s}") ;; *) return 1 ;; esac
  done <<< "$sts"
  [ "${#BL_STATUS[@]}" -eq "${#BL_IDS[@]}" ]
}

# Refuses a story whose packet lists a blocker that is not done on MAIN. Only the
# heading "## Blocked By" (any case and blanks) opens the section. A line of it is
# one or more story IDs, then an optional note; "None"; or an indented
# continuation. HTML comments and fenced blocks are skipped. It fails closed: a
# fence or comment left open in a packet that has the heading, a line that only
# looks like the heading when no section is read, and any other line are
# refused, so no blocker is passed over unread. awk marks each such case with a
# line that starts with \001.
check_blockers() {
  local content section line rest b st blockers="" open="" items=0 i
  # Groups 2 and 5: the ID, and what follows it (and its slug, if written).
  local id='((E[0-9]+-|top-)?[A-Za-z]+-[0-9]+)(-[A-Za-z0-9_-]*)?([^A-Za-z0-9].*)?$'
  local first="^[[:space:]]*([-*+]|[0-9]+[.)])?[[:space:]]*$id"
  local more="^([[:space:],;&+/]|and[[:space:]])*$id"
  local none='^[[:space:]]*([-*+]|[0-9]+[.)])?[[:space:]]*[Nn]one\.?[[:space:]]*$'
  # Two processes, not three: a pipe in $( ) costs a fork of its own. A packet
  # is text, so a variable holds it whole (trailing blank lines change nothing).
  if ! content="$(exec git show "$MAIN:$PACKET")" \
    || ! section="$(exec awk '
    { sub(/\r$/, ""); r = tolower($0) }
    !loose && r ~ /^[ \t]?[ \t]?[ \t]?#+[ \t]+\**blocked[ \t]+by\**[ \t]*(:|#+)?[ \t]*(<!--.*)?$/ { loose = $0 }
    { gsub(/<!--.*-->/, "", r) }
    r ~ /^##[ \t]+blocked[ \t]+by[ \t]*$/ { heading = 1 }
    comment { i = index($0, "-->"); if (!i) next; $0 = substr($0, i + 3); comment = 0 }
    fence   { if ($0 ~ /^[ \t]*(\140\140\140|~~~)/) fence = 0; next }
    { while ((i = index($0, "<!--")) && (j = index(substr($0, i), "-->"))) $0 = substr($0, 1, i - 1) substr($0, i + j + 2) }
    /^[ \t]*<!--/ { comment = 1; next }
    /^[ \t]*(\140\140\140|~~~)/ { fence = 1; inside = listed; next }
    /^##?[ \t]/ { listed = (tolower($0) ~ /^##[ \t]+blocked[ \t]+by[ \t]*$/); if (listed) seen = 1; next }
    listed && NF { gsub(/\]\([^)]*\)/, ""); gsub(/[][\140]|\*\*|__/, ""); print }
    END {
      if (fence && (inside || heading)) print "\001fence"
      if (loose && !seen) print "\001loose" loose
      if (comment && heading) print "\001comment"
    }
  ' <<< "$content")"; then
    fail "could not read $PACKET on $MAIN — run: git fetch origin, then start again."
  fi
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    if [ "$line" = $'\001fence' ]; then
      fail "cannot read ## Blocked By in $NAME on $MAIN: 'a fenced block that is never closed' — close the fence (a line of \`\`\` or ~~~) so the section can be read."
    elif [[ "$line" = $'\001loose'* ]]; then
      fail "cannot read ## Blocked By in $NAME on $MAIN: a line looks like that heading but is not read as one (${line#?loose}) — write it as \`## Blocked By\` on its own line, outside any comment or fenced block."
    elif [ "$line" = $'\001comment' ]; then
      fail "cannot read ## Blocked By in $NAME on $MAIN: 'an HTML comment that is never closed' — close the comment (-->) so the section can be read."
    elif [[ "$line" =~ $first ]]; then
      blockers+=" ${BASH_REMATCH[2]}" rest="${BASH_REMATCH[5]}" items=1
      while [[ "$rest" =~ $more ]]; do blockers+=" ${BASH_REMATCH[2]}" rest="${BASH_REMATCH[5]}"; done
    elif [[ "$line" =~ $none ]]; then
      items=1
    elif [ "$items" -eq 0 ] || [[ "$line" != [[:space:]]* ]]; then
      fail "cannot read this line of ## Blocked By in $NAME on $MAIN: '$line' — start each bullet with a story ID (- US-007, or - E07-US-007), or write None."
    fi
  done <<< "$section"
  if [ -n "$blockers" ] && blocker_statuses "$blockers"; then
    for ((i = 0; i < ${#BL_IDS[@]}; i++)); do
      st="${BL_STATUS[i]}"
      [ "$st" = "done" ] || open="${open:+$open, }${BL_IDS[i]} (${st:-no status})"
    done
  else
    for b in $blockers; do
      if ! st="$(status_on_main "$b" 2>&1)"; then
        fail "## Blocked By of $NAME on $MAIN lists $b (fix it there if the ID is wrong): ${st#Error: }"
      fi
      [ "$st" = "done" ] || open="${open:+$open, }$b (${st:-no status})"
    done
  fi
  [ -z "$open" ] || fail "$NAME is blocked by $open — land each with status done on $MAIN. Ask the human before you take one out of ## Blocked By in the packet there."
}

# PR mode: the packet is written on the story branch, so it need not be on MAIN
# yet. A packet there is used as in ff mode (its name, its ## Blocked By);
# otherwise the name comes from the story's branch, or from the slug.
start_pr_name() {
  NAME="" NAME_EPIC="" PACKET=""
  find_packet remove
  if [ -n "$PACKET" ]; then
    [ -z "$SLUG" ] || [ "$NAME" = "${NAME_EPIC:+$NAME_EPIC-}$ID-$SLUG" ] \
      || fail "the packet of $WANT on $MAIN is $NAME — drop the slug, or give the one it has."
    check_blockers
    return 0
  fi
  find_branch
  NAME_EPIC="$EPIC"
  if [ -n "$SLUG" ]; then
    NAME="${EPIC:+$EPIC-}$ID-$SLUG"
    rename_hint "$NAME"
    [ -z "$BRANCH" ] || [ "$BRANCH" = "story/$NAME" ] \
      || fail "$WANT already has the branch $BRANCH_SHOWN — run start $WANT without a slug, or rename it: $RENAME"
  elif [ -n "$BRANCH" ]; then
    NAME="${BRANCH#story/}"
  else
    fail "no packet for ${QUAL:+$QUAL-}$ID on $MAIN and no story branch yet — in PR mode, name the branch: story-worktree.sh start $WANT <slug>; then write the packet in the worktree (new-story.sh) and commit it there."
  fi
  log "note: no packet for ${QUAL:+$QUAL-}$ID on $MAIN yet, so its ## Blocked By is not checked — commit the packet on story/$NAME; it reaches $MAIN with the merge of the story's pull request."
}

cmd_start() {
  local root path
  resolve_main
  warn_origin_head
  if [ "$GIT_MODE" = pr ]; then
    start_pr_name
  else
    find_packet
    check_blockers
  fi
  EPIC="$NAME_EPIC"
  find_branch
  rename_hint "$NAME"
  [ -z "$BRANCH" ] || [ "$BRANCH" = "story/$NAME" ] \
    || fail "the packet is now $NAME but the story already has a branch — $RENAME"
  BRANCH="story/$NAME"
  find_worktree "$BRANCH"
  [ "$WT" != "$MAIN_TREE" ] || fail "$BRANCH is checked out in the main working tree — switch that tree to another branch first."
  refuse_missing
  if [ -z "$WT" ]; then
    root="$WT_ROOT"
    path="$root/$NAME"
    [ ! -e "$path" ] || fail "$path already exists and is not the worktree of $BRANCH — move it away, or set STORY_WORKTREE_DIR."
    [ -d "$root" ] || mkdir -p "$root"
    # --no-track: with the main branch as upstream, a plain pull or push on the
    # story branch would act on the main branch. A branch only on origin (PR
    # mode) tracks its own copy there. find_branch listed the branch.
    if [[ "$STORY_REFS" = *$'\n'"refs/heads/$BRANCH"$'\n'* ]]; then
      set -- "$path" "$BRANCH"
    elif [ "$BRANCH_REMOTE" -eq 1 ]; then
      set -- --track -b "$BRANCH" "$path" "origin/$BRANCH"
    else
      set -- --no-track -b "$BRANCH" "$path" "$MAIN"
    fi
    git worktree add -q "$@" || fail "git worktree add failed for $BRANCH at $path."
    WT_LIST="$(git worktree list --porcelain)"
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
  local line listing
  HIDDEN=""
  listing="$(git -C "$1" -c core.quotePath=false ls-files -v)" || true
  while IFS= read -r line; do
    case "$line" in
      [a-z]' '*|S' '*) if [ -e "$1/${line#? }" ]; then HIDDEN="${line#? }"; return; fi ;;
    esac
  done <<< "$listing"
}

# Whether ls -A "$1" would print anything, with no process: a folder with an
# entry, or anything else that is there (a file, a link, a dangling link). A
# pattern that matches nothing stays as written and is not there.
ls_lists() {
  local e
  if [ ! -d "$1" ]; then [ -e "$1" ] || [ -L "$1" ]; return; fi
  for e in "$1"/* "$1"/.[!.]* "$1"/..?*; do
    if [ -e "$e" ] || [ -L "$e" ]; then return 0; fi
  done
  return 1
}

# The repository's git folder, into COMMON_DIR: asked once, by the first caller.
common_dir() {
  [ -n "${COMMON_DIR:-}" ] || COMMON_DIR="$(git rev-parse --git-common-dir)"
}

# Refuse while a folder of this story other than WT exists: a worktree with the
# story's name on another branch, or what a delete that failed left behind.
refuse_leftover() {
  local line p b admin name="${BRANCH#story/}" left=""
  while IFS= read -r line; do
    case "$line" in
      "worktree "*) p="${line#worktree }" b="" ;;
      "branch "*)   b="${line#branch refs/heads/}" ;;
    esac
    [ -z "$line" ] || continue   # an empty line ends each entry
    if [ "$p" = "$MAIN_TREE" ] || [ "$p" = "$WT" ]; then continue; fi
    if [ -n "$BRANCH" ] && [ "$b" = "$BRANCH" ]; then
      # Keep the one that has the story's name.
      if [ "${p##*/}" = "$name" ]; then b="$WT"; else b="$p"; fi
      fail "two worktrees are on $BRANCH: $WT and $p — take one off it, then run this again; run: git -C '$b' checkout --detach"
    fi
    if [ -n "$BRANCH" ]; then [ "${p##*/}" = "$name" ] || continue
    else names_story "${p##*/}" || continue; fi
    fail "the story's worktree $p is not on the story branch — check out story/${p##*/} there (git checkout -b if it is gone), then run this again."
  done <<< "$WT_LIST"$'\n'   # $( ) dropped the empty line that ends the last entry
  # git keeps the name of a worktree's first folder, also after a move. With no
  # worktree on the branch, remove would delete it and leave a moved one behind.
  if [ -n "$BRANCH" ] && [ -z "$WT" ]; then
    common_dir
    for admin in "$COMMON_DIR/worktrees/$name"*; do
      # git adds digits when the name is taken.
      [[ "${admin##*/}" =~ ^"$name"[0-9]*$ ]] || continue
      p="$(cat "$admin/gitdir" 2>/dev/null || true)"; p="${p%/.git}"
      [ -n "$p" ] || continue
      case "$p" in /*|?:*) ;; *) p="$admin/$p" ;; esac   # git can store it relative
      [ -e "$p" ] || { WT="$p" WT_STATE=missing; refuse_missing; }
      fail "the story's worktree $p was moved and is not on $BRANCH — check that branch out there, or keep the folder and run start $WANT; then run remove again."
    done
  fi
  # The folders to look at, one per line (an empty line is skipped below).
  if [ -n "$BRANCH" ]; then
    left="$(git config --get "branch.$BRANCH.$LEFT_KEY")" || true
    left="${left:+$left$'\n'}$WT_ROOT/$name"
  else
    for p in "$WT_ROOT"/*; do
      if names_story "${p##*/}"; then left="${left:+$left$'\n'}$p"; fi
    done
  fi
  while IFS= read -r p; do
    if [ ! -e "$p" ] || [ "$p" -ef "$WT" ]; then continue; fi
    # A shared STORY_WORKTREE_DIR can hold another repository's worktree.
    if [ -e "$p/.git" ] && git -C "$p" rev-parse --git-dir >/dev/null 2>&1; then continue; fi
    fail "the folder $p is left from this story, but git has no worktree there — close programs that use it, copy out what you need, remove any link in it, delete it, then run this again."
  done <<< "$left"
}

# Git Bash shows a junction whose target is a volume path as a plain folder, so
# find would walk out of worktree $1 through it. Windows itself knows better. A
# reparse point without a LinkType is a folder OneDrive manages, which is searched,
# or a link Windows cannot read, such as one made in WSL, which is named.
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
    else { try { $null = $d.GetDirectories(); $todo.Push($d) } catch { $d.FullName } }
  }
}
"end"
PS
  while IFS= read -r p; do
    p="${p%$'\r'}"
    if [ "$p" = end ]; then ended=1; continue; fi
    p="${p#"$long"}"
    [ -L "$p" ] || fail "$p is a junction or a mount point this script cannot unlink — remove it (the folder it points to stays): cmd //c rmdir '$p' (for a mounted volume: mountvol '$p' /d)"
  done < <(STORY_DIR="$long$dir" powershell.exe -NoProfile -NonInteractive -Command "$script")
  [ "$ended" -eq 1 ] || fail "could not list the junctions in $1 with powershell.exe, so it is not safe to delete — fix the error above and run this again."
}

# A folder mounted at or inside worktree $1 (a bind mount, a mounted volume)
# would be emptied by the delete, and a bind mount on the same file system has
# the same device number, so the mount table is read. Windows mount points are
# reparse points, which refuse_unseen_junctions names.
refuse_mounts() {
  local real m table bs="\\"
  case "$OSTYPE" in msys*|cygwin*) return 0 ;; esac
  real="$(cd "$1" && pwd -P)" || fail "cannot read $1."
  if [ -r /proc/self/mountinfo ]; then
    # Field 5 is the mount point, with space, tab, newline and \ as \ooo.
    table="$(awk '{ print $5 }' /proc/self/mountinfo)" \
      || fail "could not read /proc/self/mountinfo, so it is not safe to delete $1."
  else
    table="$(mount | sed -n 's/^.* on \(\/.*\) type .*$/\1/p; t; s/^.* on \(\/.*\) (.*$/\1/p')" \
      || fail "could not list the mount points with mount, so it is not safe to delete $1."
    [ -n "$table" ] || fail "could not list the mount points with mount, so it is not safe to delete $1."
  fi
  while IFS= read -r m; do
    # printf %b reads octal as \0ooo.
    printf -v m '%b' "${m//"$bs"/"$bs"0}"
    case "$m" in
      "$real"|"$real"/*)
        fail "$m is a mount point inside $1, and deleting the worktree would empty what is mounted there — unmount it first: umount '$m'" ;;
    esac
  done <<< "$table"
}

# Commits that only the per-worktree refs of worktree $1 (refs/worktree/*) hold
# are lost with its git folder. Refuse while one is not on MAIN.
refuse_worktree_refs() {
  local refs r held=()
  refs="$(git -C "$1" for-each-ref --format='%(refname)' refs/worktree/)" \
    || fail "could not list the refs/worktree/ refs of $1, so it is not safe to delete — fix the error above and run this again."
  while IFS= read -r r; do
    [ -n "$r" ] || continue
    git -C "$1" merge-base --is-ancestor "$r" "$MAIN" 2>/dev/null || held+=("$r")
  done <<< "$refs"
  [ "${#held[@]}" -eq 0 ] && return 0
  fail "$1 has per-worktree refs with commits that are not on $MAIN, lost with the worktree: ${held[*]} — keep each as a branch (git -C '$1' branch <name> <ref>) and land it, or drop it: git -C '$1' update-ref -d <ref>"
}

# The links in worktree $1 that git does not track, into LINKS, and the git
# repositories in its ignored folders, into REPOS. Refuses when a link stands in
# for a tracked folder, when a repository is outside the ignored folders, or when
# another worktree, of any repository, is inside. The find and ls-files streams end with an empty record, so a failure cannot pass for a short list.
find_links() {
  local p q t i n line ended=0 magic=literal
  LINKS=() REPOS=()
  while IFS= read -r -d '' p; do
    if [ -z "$p" ]; then ended=1
    elif [ -L "$p" ]; then LINKS+=("${p#"$1"/}")
    elif [ -d "$p" ]; then p="${p%/.git}"; REPOS+=("${p#"$1"/}")
    elif [ "$p" != "$1/.git" ]; then
      line="$(cat "$p")" || fail "cannot read $p."
      case "$line" in
        'gitdir: '*/worktrees/*)
          p="${p%/.git}"
          # It can belong to another repository, whose git folder has to be named.
          q="$(git -C "$p" rev-parse --git-common-dir 2>/dev/null)" \
            || fail "another worktree is inside $1: $p — move it out first, with the git that made it."
          fail "another worktree is inside $1: $p — move it out first: git --git-dir='$q' worktree move '$p' <new path>" ;;
      esac
    fi
  done < <(find "$1" \( -type l -o -name .git \) -print0 && printf '\0')
  [ "$ended" -eq 1 ] || fail "could not search all of $1 for links, so it is not safe to delete — fix the error above and run this again."
  # check-ignore repeats the ignored ones in order: the first that is missing is
  # not ignored, or check-ignore failed.
  n="${#REPOS[@]}" i=0
  if [ "$n" -gt 0 ]; then
    while IFS= read -r -d '' p && [ "$p" = "${REPOS[i]:-}" ]; do i=$((i + 1)); done \
      < <(printf '%s\0' "${REPOS[@]}" | git -C "$1" check-ignore -z --stdin)
    [ "$i" -eq "$n" ] || fail "$1/${REPOS[i]} is a git repository of its own, in a folder git does not ignore — its commits would be lost; move its .git folder out first."
  fi
  n="${#LINKS[@]}"
  [ "$n" -gt 0 ] || return 0
  ended=0
  if [ "$(git config --bool core.ignorecase)" = true ]; then magic=literal,icase; fi
  while IFS= read -r -d '' t; do
    if [ -z "$t" ]; then ended=1; continue; fi
    for ((i = 0; i < n; i++)); do
      if [ "${LINKS[i]:-}" = "$t" ]; then unset 'LINKS[i]'; continue 2; fi
    done
    # The link is the outermost one on the way to $t.
    p="$t" q="$t"
    while :; do
      if [ -L "$1/$q" ]; then p="$q"; fi
      case "$q" in */*) q="${q%/*}" ;; *) break ;; esac
    done
    fail "$1/$p is a link, but git tracks files there — remove the link, then run: git -C '$1' checkout -- '$p'"
  done < <(printf ":($magic)%s\0" "${LINKS[@]}" | xargs -0 git -C "$1" ls-files -z -- && printf '\0')
  [ "$ended" -eq 1 ] || fail "could not compare the links in $1 with the files git tracks."
}

# Delete the story branch only while it is commit $1, the one found on MAIN: a
# later commit keeps the branch. Unlike branch -D, update-ref does not look at
# the worktrees, so refuse while one has the branch checked out, or is rebasing
# or bisecting it.
delete_branch() {
  local common trees
  common_dir; common="$COMMON_DIR"
  trees="$(git worktree list --porcelain)"
  if [[ $'\n'"$trees"$'\n' = *$'\n'"branch refs/heads/$BRANCH"$'\n'* ]] \
    || grep -qxF -e "$BRANCH" -e "refs/heads/$BRANCH" \
      "$common"/{BISECT_START,rebase-*/head-name,rebase-merge/update-refs} \
      "$common"/worktrees/*/{BISECT_START,rebase-*/head-name,rebase-merge/update-refs} 2>/dev/null; then
    fail "$BRANCH is in use by a worktree (checked out, being rebased or bisected) — free it there, then run this again."
  fi
  git update-ref -d "refs/heads/$BRANCH" "$1" \
    || fail "could not delete $BRANCH. A commit made while this ran stays on it; run this again."
  # branch -D also drops the branch's config section, the note included.
  git config --remove-section "branch.$BRANCH" 2>/dev/null || true
}

# PR mode: whether the host merged branch tip $1 by squash or rebase, so that
# its commits are not on MAIN but its changes are. Yes when any of these holds:
#  1. each commit of the branch has a patch-equal commit on MAIN (a rebase
#     merge, or a squash of one commit); a merge commit on the branch never has;
#  2. gh is installed and logged in, and a merged pull request has the tip as
#     its head (the host's own answer);
#  3. git 2.38 or later: a commit C on MAIN since the fork point already holds
#     the changes, so merging the tip into C gives C's tree. C is MAIN, then
#     each commit that changed every path the branch changed, newest first: the
#     squash commit itself still counts once MAIN has changed the same lines
#     since. A merge driver (merge=union, or merge=ours with its driver) can
#     drop the branch's side of that merge, so a changed path whose merge
#     attribute is a driver name answers no; merge.default is ignored.
# Anything else, a git that fails included, answers no: remove refuses when it
# cannot tell.
pr_merged() {
  local tip="$1" out paths mb line c t n=0 hits=0 cands="" nl=$'\n'
  out="$(exec git log --cherry-mark --right-only --format=%m "$MAIN...$tip")" || return 1
  [ -n "$out" ] || return 1
  case "$nl$out" in *"$nl"[!=]*) ;; *) return 0 ;; esac
  if command -v gh >/dev/null 2>&1; then
    out="$(exec gh pr list --head "$BRANCH" --state merged --json headRefOid --jq '.[].headRefOid' 2>/dev/null)" || out=""
    out="${out//$'\r'/}"
    case "$nl$out$nl" in *"$nl$tip$nl"*) return 0 ;; esac
  fi
  mb="$(exec git merge-base "$MAIN" "$tip")" || return 1
  paths="$(exec git -c core.quotePath=false diff --no-renames --name-only "$mb" "$tip")" || return 1
  [ -n "$paths" ] || return 0   # the branch changes no file
  # A path git quotes (a newline, a quote or a backslash in it) is not looked up.
  case "$nl$paths" in *"$nl\""*) return 1 ;; esac
  out="$(exec git -c core.quotePath=false check-attr --stdin merge <<< "$paths")" || return 1
  while IFS= read -r line; do
    case "${line##*: merge: }" in unspecified|set|unset) ;; *) return 1 ;; esac
    n=$((n + 1))
  done <<< "$out"
  out="$(exec git -c core.quotePath=false --literal-pathspecs log --no-merges --no-renames \
    '--format=%x01%H %T' --name-only --stdin "$mb..$MAIN" <<< "--$nl$paths")" || return 1
  c=""
  while IFS= read -r line; do
    case "$line" in
      $'\001'*) if [ -n "$c" ] && [ "$hits" -eq "$n" ]; then cands="$cands$c$nl"; fi
                c="${line#?}" hits=0 ;;
      ?*) hits=$((hits + 1)) ;;
    esac
  done <<< "$out"
  if [ -n "$c" ] && [ "$hits" -eq "$n" ]; then cands="$cands$c$nl"; fi
  t="$(exec git rev-parse "$MAIN^{tree}")" || return 1
  cands="$MAIN $t$nl$cands"
  while read -r c t; do
    [ -n "$c" ] || continue
    if out="$(exec git -c merge.default= -c merge.renormalize=false merge-tree --write-tree "$c" "$tip" 2>/dev/null)"; then
      [ "${out%%"$nl"*}" != "$t" ] || return 0
    elif [ "$?" -ne 1 ]; then
      return 1   # no merge-tree --write-tree (git older than 2.38), or an error
    fi
  done <<< "$cands"
  return 1
}

cmd_remove() {
  local status gitdir="" ignored p tip caller_top staged nl=$'\n' line_out wt_info="" stash=0 stash_known=0
  find_branch
  WT=""
  if [ -z "$BRANCH" ]; then refuse_leftover; log "skip: no story branch for $WANT, nothing to remove."; exit 0; fi
  resolve_main
  # A bare ID that `start` refuses is refused here too: each of its stories has a
  # qualified name (E07-<ID>, top-<ID>), and the branch found may be another's.
  find_packet remove
  find_worktree "$BRANCH"
  refuse_missing
  refuse_leftover
  if [ -n "$WT" ]; then
    [ "$WT" != "$MAIN_TREE" ] || fail "$BRANCH is checked out in the main working tree — switch that tree to another branch first."
    [ "$WT_STATE" = ok ] || fail "HEAD in $WT is not on $BRANCH — finish or abort the rebase, or check the branch out."
    caller_top="$(exec git -C "$CALLER_PWD" rev-parse --show-toplevel 2>/dev/null)" || true
    # One rev-parse for the top folder, the git folder and the autostash of an
    # unfinished merge (exit 1: none); when it fails otherwise, each is asked
    # again on its own below.
    if wt_info="$(exec git -C "$WT" rev-parse --show-toplevel --absolute-git-dir --verify --quiet MERGE_AUTOSTASH)"; then
      stash=1 stash_known=1
    elif [ "$?" -eq 1 ]; then
      stash_known=1
    fi
    case "$wt_info" in
      *"$nl"*) gitdir="${wt_info#*"$nl"}" gitdir="${gitdir%%"$nl"*}" ;;
      *) wt_info="" stash=0 stash_known=0 ;;
    esac
    [ "${wt_info%%"$nl"*}" != "$caller_top" ] \
      || fail "you are inside $WT — cd to $MAIN_TREE and run this again."
    status="$(git -C "$WT" status --porcelain --untracked-files=all)" \
      || fail "git status failed in $WT — fix the error above first."
    [ -z "$status" ] \
      || fail "$WT has uncommitted changes — commit or discard them first."
    find_hidden "$WT"
    [ -z "$HIDDEN" ] || fail "git status hides changes to $HIDDEN in $WT — run: git update-index --no-skip-worktree --no-assume-unchanged '$HIDDEN', then check it."
    if [ "$stash_known" -eq 0 ] && git -C "$WT" rev-parse --verify --quiet MERGE_AUTOSTASH >/dev/null; then
      stash=1
    fi
    if [ "$stash" -eq 1 ]; then
      fail "an unfinished merge in $WT holds uncommitted changes in its autostash — finish it, or run: git merge --abort"
    fi
    # The other commands that keep work in the worktree's git folder. A
    # cherry-pick, revert or bisect leaves uncommitted edits where status sees them.
    [ -n "$gitdir" ] || gitdir="$(git -C "$WT" rev-parse --absolute-git-dir)"
    if [ -e "$gitdir/rebase-apply/applying" ]; then
      fail "an unfinished git am in $WT still holds patches — finish it, or drop them with: git am --quit"
    elif [ -e "$gitdir/rebase-merge" ] || [ -e "$gitdir/rebase-apply" ]; then
      fail "an unfinished rebase in $WT can hold uncommitted changes in its autostash — finish it, or run: git rebase --quit (it moves them to git stash)"
    elif ls_lists "$gitdir/NOTES_MERGE_WORKTREE"; then
      fail "an unfinished notes merge in $WT holds its conflicts — run: git notes merge --commit (or --abort)"
    fi
  fi
  tip="$BRANCH_TIP"   # find_branch read it
  if ! git merge-base --is-ancestor "$tip" "$MAIN"; then
    [ "$GIT_MODE" = pr ] \
      || fail "$BRANCH has commits that are not on $MAIN — land them first (harness-git-push), or delete the branch yourself to abandon them."
    pr_merged "$tip" \
      || fail "$BRANCH: cannot tell that its changes are on $MAIN — either its pull request is not merged yet (wait until the host merges it, then run this again), or $MAIN changed the same lines since the merge (confirm on the host that the pull request is merged, then delete the worktree and the branch by hand: git worktree remove, then git branch -D $BRANCH). To abandon the changes, delete the branch yourself."
  fi
  if [ -n "$WT" ]; then
    # What git worktree remove refuses, refused here before anything is unlinked.
    [ ! -e "$gitdir/locked" ] || fail "$WT is locked — run: git worktree unlock '$WT'"
    if ls_lists "$gitdir/modules" \
      || { staged="$(git -C "$WT" ls-files -s)" && [[ "$nl$staged" = *"$nl"'160000 '* ]]; }; then
      fail "$WT has submodules, and git does not remove such a worktree — ask the human how to proceed."
    fi
    [ ! -L "$WT" ] || fail "$WT is a link — move the worktree back to that path, or run: git worktree repair <real path>"
    refuse_worktree_refs "$WT"
    refuse_mounts "$WT"
    refuse_unseen_junctions "$WT"
    find_links "$WT"
    ignored="$(git -C "$WT" -c core.quotePath=false status --porcelain --ignored --untracked-files=normal)" \
      || fail "git status failed in $WT — fix the error above first."
    # Each line's "!! " becomes "ignored: ", as sed 's/^!! /ignored: /' would.
    line_out="${nl}ignored: " ignored="$nl$ignored"
    ignored="${ignored//"$nl!! "/$line_out}"; ignored="${ignored#"$nl"}"
    # Every check has passed. Note the folder on the branch first (deleting the
    # branch drops the note), so that a delete cut short is not forgotten.
    git config "branch.$BRANCH.$LEFT_KEY" "$WT" || fail "could not write to the git config; run this again."
    [ -z "$ignored" ] || log "$ignored"
    if [ "${#REPOS[@]}" -gt 0 ]; then
      for p in "${REPOS[@]}"; do log "ignored: $p/ (a git repository, deleted with its commits)"; done
    fi
    if [ "${#LINKS[@]}" -gt 0 ]; then
      log "unlinking ${#LINKS[@]} link(s); the folders they point to stay."
      for p in "${LINKS[@]}"; do printf '%s\0' "$WT/$p"; done | xargs -0 rm -f -- \
        || fail "could not unlink every link in $WT — close programs that use the folder and run this again."
    fi
    if ! git worktree remove "$WT" || [ -e "$WT" ]; then
      fail "git could not delete all of $WT — close programs that use the folder and run this again; it says what to do if a part is left."
    fi
  fi
  delete_branch "$tip"
  log "removed: ${WT:-no worktree}, branch $BRANCH"
}

"cmd_$CMD"
