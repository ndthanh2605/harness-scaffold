#!/usr/bin/env bash
#
# scripts/list-packets.sh — list the story packets (or their workpads), one path
# per line, relative to the repository root (the parent of this script's dir).
#
# The one rule every harness script uses to find story packets: harness-check.sh,
# harness-doctor.sh, deviations.sh, story-worktree.sh and .harness/deviation-scan
# call this script instead of each globbing on its own.
#
# A location is docs/stories/ or an epic folder docs/stories/epics/E<N>-<slug>/
# (E, one or more digits, then a dash: E07-auth, E7-old, E100-big; the epic
# shape every packet reader uses). In a location:
#   packet   <ID>-<slug>.md that is not *.workpad.md (normal lane), and
#            <folder>/execplan.md (a high-risk bundle);
#   workpad  <ID>-<slug>.workpad.md, and <folder>/workpad.md.
# <ID> is the story ID shape (lp_id_shape below): a letter, then letters, digits
# or '_', a dash, digits (US-007, BUG-001, a tracker key such as R2D2-45 or
# MY_PROJ-1); the name is the ID alone or the ID, a dash and more.
# Nothing deeper counts: a file in artifacts/ or in a bundle's subfolder is not a
# packet. Any folder's execplan.md and workpad.md are read as a bundle's, whatever
# the folder's name (artifacts/ and epics/ too). A file that is a symbolic link is
# never listed. In the working tree a linked folder is followed; in a git ref a
# link is only a link, so it is not.
#
# Usage: bash scripts/list-packets.sh [--ref <rev>] [--workpads | --all] [--ids]
#   (none)       the packets in the working tree
#   --ref <rev>  read the tree of <rev> (git ls-tree), not the working tree
#   --workpads   list the workpads instead of the packets
#   --all        list both
#   --ids        print "<path>\t<ID>\t<epic>" per line: the story ID of the file
#                name (of the folder, for a bundle's execplan.md and workpad.md)
#                and the epic (E07) of an epic folder; "-" stands for none (a
#                bundle folder whose name has no ID; a path outside epics/), so
#                that `IFS=$'\t' read` never merges an empty field. Callers read
#                the ID here instead of parsing the name.
#
# Output is in byte order (LC_ALL=C). Exit 0 (also when nothing is found), 2 on
# wrong usage or when the tree of <rev> cannot be read.
#
# Bash builtins, then one sort (working tree) or one git (a ref, whose order is
# already byte order).
# Shell conventions: scripts/README.md (bash 3.2).
#
set -uo pipefail

# Sourced (story-worktree.sh does, to skip a bash per call), this file only
# defines lp_keep and list_packets_ref, and keeps the caller's folder; the
# options above are the ones story-worktree.sh already sets.

# The one definition of the story ID shape and the epic shape. A script that
# must match an ID in text that is not a listed path (a branch name, a command
# argument, a "Blocked By" line, a closure claim) writes these same two shapes,
# letter for letter: case_story_id_shape_one in tests/run.sh fails on any other
# spelling in scripts/*.sh and .harness/*.example.
lp_id_shape='[A-Za-z][A-Za-z0-9_]*-[0-9]+'
lp_epic_shape='E[0-9]+'
# The story ID at the start of a file name: <ID> alone or <ID>-<more>.
lp_id_re="^($lp_id_shape)(-|\$)"
# An epic folder's name: E, one or more digits, a dash.
lp_epic_re="^($lp_epic_shape)-"
# 1 (set by --ids): lp_keep adds the ID and epic to each line.
LP_IDS=0

# Adds $1 to LP_LIST when it is a packet or a workpad that $2 (packets, workpads
# or all) asks for. $1 is a path from the root; case patterns let * match a
# slash, so each level is checked.
lp_keep() {
  local p="${1#docs/stories/}" kind="" name="" id=- epic=-
  case "$p" in
    epics/*/*)
      p="${p#epics/}"
      if ! [[ "${p%%/*}" =~ $lp_epic_re ]]; then return 0; fi
      epic="${BASH_REMATCH[1]}"
      p="${p#*/}" ;;
  esac
  case "$p" in
    */*/*) return 0 ;;
    */execplan.md) kind=packets ;;
    */workpad.md) kind=workpads ;;
    */*) return 0 ;;
    *.workpad.md) kind=workpads name="${p%.workpad.md}" ;;
    *.md) kind=packets name="${p%.md}" ;;
    *) return 0 ;;
  esac
  if [ -n "$name" ] && ! [[ "$name" =~ $lp_id_re ]]; then return 0; fi
  if [ "$2" != all ] && [ "$2" != "$kind" ]; then return 0; fi
  if [ "$LP_IDS" -eq 1 ]; then
    # A bundle's ID is its folder's; a folder named otherwise has none.
    if [[ "${name:-${p%%/*}}" =~ $lp_id_re ]]; then id="${BASH_REMATCH[1]}"; fi
    LP_LIST="$LP_LIST$1"$'\t'"$id"$'\t'"$epic"$'\n'
  else
    LP_LIST="$LP_LIST$1"$'\n'
  fi
}

# The paths in the tree of rev $1 that $2 asks for, read in the repository at
# folder $3, into LP_LIST: one per line, each line ending in a newline. Returns
# 2 when the tree cannot be read.
list_packets_ref() {
  local tree meta path
  LP_LIST=""
  tree="$(exec git -C "$3" -c core.quotePath=false ls-tree -r "$1" -- docs/stories 2>/dev/null)" \
    || return 2
  # "<mode> <type> <object>\t<path>"; mode 120000 is a link, 160000 a submodule.
  while IFS=$'\t' read -r meta path; do
    case "$meta" in 120000\ *|160000\ *|'') continue ;; esac
    lp_keep "$path" "$2"
  done <<< "$tree"
}

if [ "${BASH_SOURCE[0]}" != "$0" ]; then return 0; fi

die() { printf 'list-packets.sh: %s\n' "$1" >&2; exit 2; }

ref="" have_ref=0 want=packets
while [ "$#" -gt 0 ]; do
  case "$1" in
    --ref) [ "$#" -ge 2 ] && [ -n "$2" ] || die "--ref needs a revision"; ref="$2"; have_ref=1; shift 2 ;;
    --workpads) want=workpads; shift ;;
    --all) want=all; shift ;;
    --ids) LP_IDS=1; shift ;;
    -h|--help) sed -n '2,/^$/s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) die "unknown argument '$1'" ;;
  esac
done

case "$0" in */*) CDPATH='' cd -- "${0%/*}/.." ;; *) cd .. ;; esac || die "cannot enter the repository root"

if [ "$have_ref" -eq 1 ]; then
  list_packets_ref "$ref" "$want" . || die "cannot read the tree of '$ref'"
  printf '%s' "$LP_LIST"
else
  LP_LIST=""
  shopt -s nullglob
  for f in docs/stories/*-[0-9]*.md docs/stories/*/execplan.md docs/stories/*/workpad.md \
           docs/stories/epics/E[0-9]*-*/*-[0-9]*.md \
           docs/stories/epics/E[0-9]*-*/*/execplan.md \
           docs/stories/epics/E[0-9]*-*/*/workpad.md; do
    if [ -f "$f" ] && [ ! -L "$f" ]; then lp_keep "$f" "$want"; fi
  done
  if [ -n "$LP_LIST" ]; then LC_ALL=C sort <<< "${LP_LIST%$'\n'}"; fi
fi
