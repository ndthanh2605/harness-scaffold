#!/usr/bin/env bash
#
# scripts/deviations.sh — list the plan deviations recorded in the story workpads.
#
# Read-only report (US-032): it reads every workpad of the current tree and
# prints one line per `### D<n>` entry. It is not a gate; the gates are
# scripts/harness-check.sh (an open deviation on a `done` story) and
# .harness/deviation-scan. It writes nothing and keeps no store.
#
# Workpads (relative to the repository root, the parent of this script's dir):
#   docs/stories/*.workpad.md              docs/stories/<ID>-<slug>/workpad.md
#   docs/stories/epics/E*/*.workpad.md     docs/stories/epics/E*/<ID>-<slug>/workpad.md
#
# Output, one line per entry:
#   <story> D<n> <status> | <title> | invariant: <text> | <workpad path>
#   entries: <N>, open: <M>
# <story> is the ID, with the epic in front for an epic story (E07-US-007).
#
# Exit codes: 0 listed, or nothing to list (says so); 2 wrong usage.
#
# One awk reads every workpad: forks are slow on Git Bash. Bash 3.2 and the
# common subset of gawk, mawk and BSD awk only.
#
set -euo pipefail
# Bytes, not characters, in bash and awk: the same behaviour on every awk.
export LC_ALL=C

usage() {
  cat <<'EOF'
Usage: bash scripts/deviations.sh [--status open|ratified] [--story <ID>]
                                  [--invariant <text>]
       bash scripts/deviations.sh -h | --help

Lists every plan deviation (a `### D<n>` entry under `## Deviations`) recorded
in the workpads of the current tree: story, entry, status, title, the
`Crosses invariant` text and the workpad path. The last line gives the number
of entries listed and how many of them are open.

  --status open|ratified  only entries with that status
  --story <ID>            only that story: US-007 matches it in every epic,
                          E07-US-007 only the one in epic E07
  --invariant <text>      only entries whose `Crosses invariant` text contains
                          <text> (plain text, case ignored)

The options combine: an entry must satisfy all of them. An entry whose status
is not open or ratified is listed as `unknown`; a missing `Crosses invariant`
field is shown as `(missing)`. Entries inside HTML comments and fenced code
blocks (the workpad template) are not entries.

The log covers only the current tree: the deviations of a story that has not
landed are on its own branch (its worktree), not here.

Exit 0 when it lists entries or finds none; exit 2 on wrong usage. It only reads.
EOF
}

die() {
  printf 'deviations.sh: %s\n' "$1" >&2
  usage >&2
  exit 2
}

status="" story="" inv="" got_status=0 got_story=0 got_inv=0
re_story='^([Ee][0-9]+-)?[A-Za-z]+-[0-9]+$'
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --status)
      [ $# -ge 2 ] || die "--status needs a value (open or ratified)"
      [ "$got_status" -eq 0 ] || die "--status was given twice"
      case "$2" in open|ratified) ;; *) die "--status must be open or ratified, not '$2'" ;; esac
      status="$2"; got_status=1; shift 2 ;;
    --story)
      [ $# -ge 2 ] || die "--story needs a story ID"
      [ "$got_story" -eq 0 ] || die "--story was given twice"
      [[ "$2" =~ $re_story ]] || die "--story must look like US-007 or E07-US-007, not '$2'"
      story="$2"; got_story=1; shift 2 ;;
    --invariant)
      [ $# -ge 2 ] || die "--invariant needs a text"
      [ "$got_inv" -eq 0 ] || die "--invariant was given twice"
      [ -n "$2" ] || die "--invariant needs a non-empty text"
      inv="$2"; got_inv=1; shift 2 ;;
    *) die "unknown argument '$1'" ;;
  esac
done

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# The four workpad locations, root first, then each epic, each in name order.
files=()
for p in docs/stories/* docs/stories/epics/E*/*; do
  case "$p" in
    *.workpad.md) if [ -f "$p" ]; then files+=("$p"); fi ;;
    *) if [ -f "$p/workpad.md" ]; then files+=("$p/workpad.md"); fi ;;
  esac
done
if [ "${#files[@]}" -eq 0 ]; then
  echo "deviations: no workpad found under docs/stories"
  exit 0
fi

DV_STATUS="$status" DV_STORY="$story" DV_INV="$inv" awk '
# The visible part of a line: everything outside <!-- ... --> (the comment
# state is kept in inc across lines). A <!-- after an odd number of backticks
# is inline code, not a comment.
function strip(s,   out, p, off, q, pre) {
  out = ""
  while (s != "") {
    if (inc) {
      p = index(s, "-->")
      if (p == 0) return out
      s = substr(s, p + 3)
      inc = 0
    } else {
      off = 0; q = 0
      while ((p = index(substr(s, off + 1), "<!--")) > 0) {
        q = off + p
        pre = substr(s, 1, q - 1)
        if (gsub(/`/, "`", pre) % 2 == 0) break
        off = q + 3; q = 0
      }
      if (q == 0) return out s
      out = out substr(s, 1, q - 1)
      s = substr(s, q + 4)
      inc = 1
    }
  }
  return out
}
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
# Story id and epic of the workpad path, into sid (epic in front) and gid.
function ids(path,   rest, n, name, epic) {
  rest = path; epic = ""
  sub(/^docs\/stories\//, "", rest)
  if (substr(rest, 1, 6) == "epics/") {
    rest = substr(rest, 7)
    n = index(rest, "/")
    name = substr(rest, 1, n - 1)
    rest = substr(rest, n + 1)
    epic = name
    if (match(name, /^E[0-9]+/)) epic = substr(name, 1, RLENGTH)
  }
  n = index(rest, "/")
  if (n > 0) name = substr(rest, 1, n - 1)
  else { name = rest; sub(/\.workpad\.md$/, "", name) }
  if (match(name, /^[A-Za-z]+-[0-9]+/)) name = substr(name, 1, RLENGTH)
  gid = name
  sid = (epic != "") ? epic "-" name : name
}
# Start an entry from its heading line: number, title, status.
function open_entry(h,   t, off, s, lastp, lastl, st, w, rest) {
  t = h
  sub(/^###[ \t]+/, "", t)
  match(t, /^D[0-9]+/)
  num = substr(t, 1, RLENGTH)
  t = substr(t, RLENGTH + 1)
  # The last "(status:" of the heading carries the status; the title is before it.
  lastp = 0; off = 0; s = t
  while (match(s, /\([ \t]*[Ss][Tt][Aa][Tt][Uu][Ss][ \t]*:/)) {
    lastp = off + RSTART; lastl = RLENGTH
    off = off + RSTART + RLENGTH - 1
    s = substr(s, RSTART + RLENGTH)
  }
  st = ""
  if (lastp > 0) { st = substr(t, lastp + lastl); t = substr(t, 1, lastp - 1) }
  sub(/^[ \t]*(—|–|-|:)?[ \t]*/, "", t)
  title = trim(t)
  if (title == "") title = "(untitled)"
  status = "unknown"
  sub(/^[ \t]+/, "", st)
  if (match(st, /^[A-Za-z_]+/)) {
    w = tolower(substr(st, 1, RLENGTH))
    rest = substr(st, RLENGTH + 1)
    # open | ratified is the template placeholder; open-ended is another word.
    if ((w == "open" || w == "ratified") && rest !~ /^[ \t]*\|/ && rest !~ /^[-A-Za-z0-9_]/) status = w
  }
  inv = ""; invset = 0; infield = 0; active = 1
}
function finish(   ok) {
  if (!active) return
  active = 0
  if (fstatus != "" && status != fstatus) return
  if (fstory != "") {
    if (wantepic) { if (tolower(sid) != fstory) return }
    else if (tolower(gid) != fstory) return
  }
  if (finv != "" && index(tolower(inv), finv) == 0) return
  total++
  if (status == "open") nopen++
  printf "%s %s %s | %s | invariant: %s | %s\n", sid, num, status, title, (inv == "" ? "(missing)" : inv), path
}
BEGIN {
  fstatus = ENVIRON["DV_STATUS"]
  fstory = tolower(ENVIRON["DV_STORY"])
  finv = tolower(ENVIRON["DV_INV"])
  wantepic = (fstory ~ /^e[0-9]+-/)
}
FNR == 1 {
  finish()
  path = FILENAME
  ids(path)
  inc = 0; fence = ""
}
{
  sub(/\r$/, "")
  if (fence != "") {
    t = $0; sub(/^[ \t]+/, "", t)
    if (substr(t, 1, 3) == fence) fence = ""
    next
  }
  if (!inc) {
    t = $0; sub(/^[ \t]+/, "", t)
    c = substr(t, 1, 3)
    if (c == "```" || c == "~~~") { fence = c; infield = 0; next }
  }
  vis = strip($0)
  if (vis ~ /^#+([ \t]|$)/) {
    finish()
    if (vis ~ /^###[ \t]+D[0-9]+([^0-9A-Za-z]|$)/) open_entry(vis)
  } else if (active) {
    low = tolower(vis)
    if (vis ~ /^[ \t]*$/) infield = 0
    else if (match(low, /^[ \t]*([-*+][ \t]+)?[*_]*crosses[ \t]+invariants?[*_]*[ \t]*:(\*\*|__)?/)) {
      if (!invset) {
        invset = 1; infield = 1
        inv = trim(substr(vis, RLENGTH + 1))
      } else infield = 0
    } else if (vis ~ /^[ \t]*([-*+]|[0-9]+[.)])[ \t]/) infield = 0
    else if (infield) {
      t = trim(vis)
      inv = (inv == "") ? t : inv " " t
    }
  }
}
END {
  finish()
  if (total == 0) print "deviations: no entry matches the filters (or no entry in any workpad)"
  else printf "entries: %d, open: %d\n", total, nopen
}
' "${files[@]}"
