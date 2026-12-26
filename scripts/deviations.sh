#!/usr/bin/env bash
#
# scripts/deviations.sh — list the plan deviations recorded in the story workpads.
#
# Read-only report: it reads every workpad of the current tree and
# prints one line per `### D<n>` entry. It is not a gate; the gates are
# scripts/harness-check.sh (an open deviation on a `done` story) and
# .harness/deviation-scan. It writes nothing and keeps no store.
#
# Workpads (relative to the repository root, the parent of this script's dir),
# as scripts/list-packets.sh --workpads lists them:
#   docs/stories/<ID>-*.workpad.md               docs/stories/<ID>-<slug>/workpad.md
#   docs/stories/epics/E<N>-*/<ID>-*.workpad.md  docs/stories/epics/E<N>-*/<ID>-<slug>/workpad.md
#
# Output, one line per entry:
#   <story> D<n> <status> | <title> | invariant: <text> | <workpad path>
#   entries: <N>, open: <M>
# <story> is the ID, with the epic in front for an epic story (E07-US-007).
#
# Exit codes: 0 listed, or nothing to list (says so); 2 wrong usage.
#
# One awk reads every workpad.
# Shell conventions: scripts/README.md (bash 3.2).
#
set -euo pipefail
# Bytes, not characters, in bash and awk: the same behaviour on every awk.
export LC_ALL=C

usage() {
  cat <<'EOF'
Usage: bash scripts/deviations.sh [--status open|ratified] [--story <ID>]
                                  [--invariant <text>]
       bash scripts/deviations.sh -h | --help

Lists every plan deviation recorded in the workpads of the current tree:
story, entry, status, title, the `Crosses invariant` text and the workpad path.
The last line reads `entries: N, open: M, unknown: U`, plus `, warnings: K`
when there are warnings.

An entry is a heading `### D<n> - title  (status: open)` (or ratified): three
hashes, then D and a number. It is read under any heading, not only under
`## Deviations`. Its field is a line `- Crosses invariant: text` (or
`- Invariant crossed: text`) that may wrap over the following lines.

  --status open|ratified  only entries with that status
  --story <ID>            only that story: US-007 matches it in every epic,
                          E07-US-007 only the one in epic E07 (the epic with
                          an uppercase E, as its folder is named; the ID in
                          any case)
  --invariant <text>      only entries whose `Crosses invariant` text contains
                          <text> (plain text, case ignored)

The options combine: an entry must satisfy all of them. An entry whose status
is not open or ratified, or that has more than one `(status: ...)`, is listed
as `unknown`; a missing `Crosses invariant` field is shown as `(missing)`.
Entries inside HTML comments and fenced code blocks (the workpad template) are
not entries.

A deviation that cannot be read is never dropped silently: a warning goes to
stderr (the entries go to stdout, so a piped list stays clean) when a
`## Deviations` section mentions `D<n>` or `status:` but yields no entry, when a
heading looks like an entry but is not `### D<n>` (`#### D2`, `### **D4**`,
`### Deviation 7`), when a line of a `## Deviations` section starts like an entry
(`**D2 (status: open).**`, `- D3 (status: open)`, ` ### D4`, `###D5`) but is not a
heading, and when a workpad ends inside an open comment or code
fence. Warnings of the workpads that `--story` selects are shown even when no
entry matches. They do not change the exit code.

The log covers only the current tree: the deviations of a story that has not
landed are on its own branch (its worktree), not here.

Exit 0 when it lists entries or finds none; exit 2 on wrong usage, or when
scripts/list-packets.sh cannot list the workpads. It only reads.
EOF
}

die() {
  printf 'deviations.sh: %s\n' "$1" >&2
  usage >&2
  exit 2
}

status="" story="" inv="" got_status=0 got_story=0 got_inv=0 wantepic=0
# The epic and story-ID shapes of scripts/list-packets.sh (lp_epic_shape,
# lp_id_shape), letter for letter: the epic is an uppercase E and digits, as in
# every epic folder name the lister reads.
re_story='^(E[0-9]+-)?[A-Za-z]+-[0-9]+$'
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
      if [ -n "${BASH_REMATCH[1]}" ]; then wantepic=1; fi
      story="$2"; got_story=1; shift 2 ;;
    --invariant)
      [ $# -ge 2 ] || die "--invariant needs a text"
      [ "$got_inv" -eq 0 ] || die "--invariant was given twice"
      [ -n "$2" ] || die "--invariant needs a non-empty text"
      inv="$2"; got_inv=1; shift 2 ;;
    *) die "unknown argument '$1'" ;;
  esac
done

case "$0" in */*) CDPATH='' cd -- "${0%/*}/.." ;; *) cd .. ;; esac

# The workpads, by the rule every harness script shares, in byte order: the
# root first, then each epic. --ids adds each one's story ID and epic, which
# the awk reads from its stdin instead of parsing the path: not from an
# environment variable, which Linux caps at 128 KiB (E2BIG, ~1,600 workpads).
listed="$(bash scripts/list-packets.sh --workpads --ids)" || {
  printf 'deviations.sh: could not list the workpads with scripts/list-packets.sh — restore it from the harness (install-harness.sh --update)\n' >&2
  exit 2
}
files=()
while IFS=$'\t' read -r p _; do
  if [ -n "$p" ]; then files+=("$p"); fi
done <<< "$listed"
if [ "${#files[@]}" -eq 0 ]; then
  echo "deviations: no workpad found under docs/stories"
  exit 0
fi

# The last command: exec saves the fork, and the exit code of awk is the script's.
export DV_STATUS="$status" DV_STORY="$story" DV_INV="$inv" DV_WANTEPIC="$wantepic"
exec awk '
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
# Story id and epic of the workpad path, as scripts/list-packets.sh --ids gave
# them ("-" for none), into sid (epic in front) and gid. A bundle folder whose
# name carries no ID stands for the story by its whole name.
function ids(path,   name, epic) {
  name = lid[path]; epic = lep[path]
  if (epic == "-") epic = ""
  if (name == "-" || name == "") { name = path; sub(/\/[^\/]*$/, "", name); sub(/.*\//, "", name) }
  gid = name
  sid = (epic != "") ? epic "-" name : name
}
# Start an entry from its heading line: number, title, status.
function open_entry(h,   t, off, s, firstp, firstl, ngroups, st, w, rest) {
  t = h
  sub(/^###[ \t]+/, "", t)
  match(t, /^D[0-9]+/)
  num = substr(t, 1, RLENGTH)
  t = substr(t, RLENGTH + 1)
  # The "(status:" of the heading carries the status; the title is before it.
  # With more than one group the status cannot be told: it stays unknown.
  firstp = 0; ngroups = 0; off = 0; s = t
  while (match(s, /\([ \t]*[Ss][Tt][Aa][Tt][Uu][Ss][ \t]*:/)) {
    if (ngroups == 0) { firstp = off + RSTART; firstl = RLENGTH }
    ngroups++
    off = off + RSTART + RLENGTH - 1
    s = substr(s, RSTART + RLENGTH)
  }
  st = ""
  if (firstp > 0) { st = substr(t, firstp + firstl); t = substr(t, 1, firstp - 1) }
  if (ngroups > 1) st = ""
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
# A warning for the workpad being read, when the story filter selects it.
function warn(msg) {
  if (fpass) wn[++nw] = "deviations: warning: " path ": " msg
}
# The end of a `## Deviations` section: text that mentions an entry but none was read.
function endsec() {
  if (insec && sechit && !secparsed && !linewarned)
    warn("## Deviations mentions D<n> or status: but no entry was read (an entry heading must read ### D<n> - title (status: open or ratified))")
  insec = 0
}
# The end of a workpad.
function endfile() {
  if (path == "") return
  finish()
  endsec()
  if (inc) warn("ends inside an open HTML comment; entries after it may be hidden")
  else if (fence != "") warn("ends inside an open code fence; entries after it may be hidden")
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
  if (status == "unknown") nunk++
  printf "%s %s %s | %s | invariant: %s | %s\n", sid, num, status, title, (inv == "" ? "(missing)" : inv), path
}
BEGIN {
  fstatus = ENVIRON["DV_STATUS"]
  fstory = tolower(ENVIRON["DV_STORY"])
  finv = tolower(ENVIRON["DV_INV"])
  wantepic = (ENVIRON["DV_WANTEPIC"] == 1)
  # The workpad list comes on stdin; the workpads themselves are the arguments.
  while ((getline dv_row < "/dev/stdin") > 0) {
    split(dv_row, dv_c, "\t"); lid[dv_c[1]] = dv_c[2]; lep[dv_c[1]] = dv_c[3]
  }
}
FNR == 1 {
  endfile()
  path = FILENAME
  ids(path)
  fpass = (fstory == "") || (wantepic ? tolower(sid) == fstory : tolower(gid) == fstory)
  inc = 0; fence = ""; insec = 0; secparsed = 0; sechit = 0; linewarned = 0
}
{
  sub(/\r$/, "")
  if (fence != "") {
    # Only a run of the same character, at least as long as the opener and
    # with nothing after it, closes the fence.
    t = $0; sub(/^[ \t]+/, "", t)
    if ((fence == "~") ? (t ~ /^~+[ \t]*$/) : (t ~ /^`+[ \t]*$/)) {
      sub(/[ \t]+$/, "", t)
      if (length(t) >= flen) fence = ""
    }
    next
  }
  if (!inc) {
    # An opener: three or more ` or ~ after any list markers; a backtick
    # opener has no further backtick on its line (that is inline code).
    t = $0; sub(/^[ \t]+/, "", t)
    while (match(t, /^([-*+]|[0-9]+[.)])[ \t]+/)) t = substr(t, RLENGTH + 1)
    if (match(t, /^(```+|~~~+)/)) {
      c = substr(t, 1, 1)
      if (c == "~" || index(substr(t, RLENGTH + 1), "`") == 0) { fence = c; flen = RLENGTH; infield = 0; next }
    }
  }
  vis = strip($0)
  if (insec && (vis ~ /(^|[^A-Za-z0-9])D[0-9]/ || vis ~ /[Ss][Tt][Aa][Tt][Uu][Ss][ \t]*:/)) sechit = 1
  # In a Deviations section, a line that starts like an entry (indentation,
  # list marker, hashes, emphasis, then D<n>) and carries a "(status:" but is
  # not a well-formed heading is a deviation that was not read.
  if (insec && vis !~ /^#+[ \t]/ && tolower(vis) ~ /^[ \t]*([-*+][ \t]+|[0-9]+[.)][ \t]+)?(#+[ \t]*)?[*_]*d[0-9]+.*\([ \t]*status[ \t]*:/) {
    warn("deviation not read as an entry (it must read ### D<n> - title (status: open or ratified)): " substr(trim(vis), 1, 80))
    linewarned = 1
  }
  if (vis ~ /^#+([ \t]|$)/) {
    finish()
    if (vis ~ /^##?([ \t]|$)/) { endsec(); insec = (vis ~ /^##[ \t]+[Dd]eviations?([^A-Za-z]|$)/); secparsed = 0; sechit = 0; linewarned = 0 }
    if (vis ~ /^###[ \t]+D[0-9]+([^0-9A-Za-z]|$)/) { open_entry(vis); secparsed++ }
    else if (tolower(vis) ~ /^#+[ \t]+[*_]*(d|deviation)[ \t]*[0-9]+/)
      { warn("heading not read as an entry (it must read ### D<n> - title (status: open or ratified)): " trim(vis)); if (insec) linewarned = 1 }
  } else if (active) {
    low = tolower(vis)
    if (vis ~ /^[ \t]*$/) infield = 0
    else if (match(low, /^[ \t]*([-*+][ \t]+)?[*_]*(crosses[ \t]+invariants?|invariants?[ \t]+crossed)[*_]*[ \t]*:(\*\*|__)?/)) {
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
  endfile()
  # Warnings go to stderr, after the entries, so a list piped to another tool
  # stays clean and the warnings still reach the terminal.
  fflush()
  for (i = 1; i <= nw; i++) print wn[i] > "/dev/stderr"
  if (total == 0) {
    printf "deviations: no entry matches the filters (or no entry in any workpad)"
    if (nw > 0) printf " (warnings: %d)", nw
    printf "\n"
  } else {
    printf "entries: %d, open: %d, unknown: %d", total, nopen, nunk
    if (nw > 0) printf ", warnings: %d", nw
    printf "\n"
  }
}
' "${files[@]}" <<< "$listed"
