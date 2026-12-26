#!/usr/bin/env bash
#
# new-story.sh — scaffold a story packet from the templates in docs/templates/.
#
# Usage: new-story.sh <US-ID> <slug> [--high-risk]
#   normal lane (default): docs/stories/<US-ID>-<slug>.md  + <...>.workpad.md
#   --high-risk         : docs/stories/<US-ID>-<slug>/ bundle (overview, design,
#                         execplan, validation, workpad)
#
# Pure file operations — language-agnostic. Story paths in the templates
# (US-XXX.md, US-XXX.workpad.md, US-XXX/workpad.md) become the real
# <US-ID>-<slug> paths; every other "US-XXX" becomes the ID. Refuses to
# overwrite existing files.
#
# In PR mode (.harness/git-mode holds `pr`) the ID is the story's key in the
# team's tracker (PROJ-123), or one given explicitly; run this in the story's
# worktree and commit the packet on the story branch. No file is ff mode; any
# other value is refused.
#
# Shell conventions: scripts/README.md (bash 3.2).
set -euo pipefail

case "$0" in */*) CDPATH='' cd -- "${0%/*}/.." ;; *) cd .. ;; esac

log()  { printf '%s\n' "$*"; }
fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }

# The git mode of the repository in folder $1, into GIT_MODE: .harness/git-mode
# holds ff or pr, with only blanks and line ends around it (and a UTF-8 BOM
# before it); no file is ff. Anything else is refused, UTF-16 by name.
# story-worktree.sh carries the same function, letter for letter
# (tests/run.sh git_mode_reader_one).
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

ID="" SLUG="" HIGH_RISK=0
for arg in "$@"; do
  case "$arg" in
    --high-risk) HIGH_RISK=1 ;;
    -h|--help)   sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*)          fail "unknown option '$arg'" ;;
    *) if [ -z "$ID" ]; then ID="$arg"; elif [ -z "$SLUG" ]; then SLUG="$arg"; else fail "unexpected argument '$arg'"; fi ;;
  esac
done

[ -n "$ID" ] && [ -n "$SLUG" ] || fail "usage: new-story.sh <US-ID> <slug> [--high-risk]"
# The story-ID shape: lp_id_shape of scripts/list-packets.sh, letter for letter.
grep -qE '^[A-Za-z]+-[0-9]+$' <<< "$ID"   || fail "ID '$ID' should look like US-001"
grep -qE '^[a-z0-9-]+$'       <<< "$SLUG" || fail "slug '$SLUG' should be kebab-case (a-z, 0-9, -)"
read_git_mode .

# One packet per ID. The packet this run would write (same slug, same lane) is
# left to the overwrite refusal below.
own="docs/stories/${ID}-${SLUG}.md"
[ "$HIGH_RISK" -eq 0 ] || own="docs/stories/${ID}-${SLUG}"
# A folder counts as a high-risk bundle only with its execplan.md (not, say,
# a US-NNN-artifacts/ folder).
for p in docs/stories/"$ID"-*; do
  case "$p" in
    *.workpad.md) continue ;;
    *.md) ;;
    *) [ -f "$p/execplan.md" ] || continue ;;
  esac
  [ "$p" != "$own" ] || continue
  [ "$GIT_MODE" = pr ] || fail "ID '$ID' is already used by '$p' — pick the next free ID"
  fail "ID '$ID' is already used by '$p' — take the story's own key from your tracker"
done

# Title Case the slug for the heading, e.g. install-harness -> Install Harness.
title="$(printf '%s' "$SLUG" | tr '-' ' ' | awk '{for(i=1;i<=NF;i++){$i=toupper(substr($i,1,1)) substr($i,2)}; print}')"

# Copy a template into place with US-XXX substituted, refusing to clobber.
# Story paths go first: once US-XXX is replaced, they can no longer be matched.
# ID and SLUG are validated above, so they are safe in a sed replacement.
emit() {  # $1 = template path, $2 = destination path
  [ -f "$1" ] || fail "template '$1' not found"
  [ -e "$2" ] && fail "refusing to overwrite existing '$2'"
  sed -e "s|US-XXX\.workpad\.md|${ID}-${SLUG}.workpad.md|g" \
      -e "s|US-XXX/workpad\.md|${ID}-${SLUG}/workpad.md|g" \
      -e "s|US-XXX\.md|${ID}-${SLUG}.md|g" \
      -e "s/US-XXX/${ID}/g" "$1" > "$2"
  log "created $2"
}

if [ "$HIGH_RISK" -eq 1 ]; then
  dir="docs/stories/${ID}-${SLUG}"
  [ -e "$dir" ] && fail "refusing to overwrite existing '$dir'"
  mkdir -p "$dir"
  for part in overview design execplan validation workpad; do
    emit "docs/templates/high-risk-story/${part}.md" "${dir}/${part}.md"
  done
  # Set the execplan heading to something meaningful.
  sed -i "1s|.*|# ${ID} ${title} — Exec Plan|" "${dir}/execplan.md"
  log ""
  log "High-risk story bundle ready at ${dir}/ (fill in overview/design/execplan/validation, set Status when work starts)."
  [ "$GIT_MODE" = ff ] || log "PR mode: commit it on the story branch; it reaches the main branch with the merge of the story's pull request."
else
  story="docs/stories/${ID}-${SLUG}.md"
  workpad="docs/stories/${ID}-${SLUG}.workpad.md"
  emit "docs/templates/story.md"          "$story"
  emit "docs/templates/story.workpad.md"  "$workpad"
  sed -i "1s|.*|# ${ID} ${title}|" "$story"
  log ""
  log "Story ready at ${story} (+ workpad); its status is todo. Set Status to in_progress when work starts."
  [ "$GIT_MODE" = ff ] || log "PR mode: commit it on the story branch; it reaches the main branch with the merge of the story's pull request."
fi
