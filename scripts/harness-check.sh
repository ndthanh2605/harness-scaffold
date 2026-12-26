#!/usr/bin/env bash
#
# harness-check.sh — language-agnostic harness self-check (doc-lint).
#
# Validates the harness's OWN artifacts (stories, workpads, decisions, the test
# matrix). It needs zero product code, so it is the always-on base of
# `validate.sh quick` and gives a harness-only repo a real, green validation rung.
#
# Exit 0 = clean. 1 = one or more violations (all are reported, not just the
# first). 2 = it could not run (it cannot enter the repository root, or
# scripts/list-packets.sh cannot list the packets), so nothing was checked; it
# also exits 2, when no violation was found, if grep cannot read a file the
# citation rules scan, as those rules did not run in full. It is strict on core invariants and lenient on optional/newer
# sections (checked only when present) so it stays green on pre-existing stories.
#
set -uo pipefail   # deliberately not -e: collect every violation before exiting

# Builtins only: this runs on every gate. Shell conventions: scripts/README.md.
case "$0" in */*) CDPATH='' cd -- "${0%/*}/.." ;; *) cd .. ;; esac || exit 2

VALID_STATUS_RE='^(todo|in_progress|human_review|merging|rework|done|blocked)$'
violations=0

viol() { printf 'FAIL: %s\n' "$*" >&2; violations=$((violations + 1)); }
ok()   { printf 'ok: %s\n' "$*"; }
warn() { printf 'warn: %s\n' "$*"; }  # reported, never a violation

# --- Collect story packets ------------------------------------------------------
# scripts/list-packets.sh holds the one rule every harness script uses (normal
# packets at docs/stories/ root or directly in an epic folder, high-risk bundles
# by their execplan.md; no workpad, no link, nothing under artifacts/).
# No Status/AC-based filtering: a real packet missing `## Status` must fail.
# --ids gives each packet's story ID and epic, so this script never parses a
# packet's name: pk_id and pk_epic hold them (empty for none).
normal_stories=() hr_execplans=() skill_mds=()
declare -A pk_id=() pk_epic=()
packet_list="$(bash scripts/list-packets.sh --ids)" || {
  printf 'harness-check.sh: could not list the story packets with scripts/list-packets.sh, so nothing was checked — restore it from the harness (install-harness.sh --update)\n' >&2
  exit 2
}
while IFS=$'\t' read -r f pid pep; do
  [ -n "$f" ] || continue
  [ "$pid" = - ] || pk_id[$f]="$pid"
  [ "$pep" = - ] || pk_epic[$f]="$pep"
  case "$f" in
    */execplan.md) hr_execplans+=("$f") ;;
    *) normal_stories+=("$f") ;;
  esac
done <<< "$packet_list"
# The SKILL.md list of the rule budget, in name order; a linked skill folder is
# skipped.
for f in .claude/skills/*/SKILL.md; do
  [ -f "$f" ] && [ ! -L "${f%/SKILL.md}" ] && skill_mds+=("$f")
done

packet_count=$(( ${#normal_stories[@]} + ${#hr_execplans[@]} ))

# Story ID -> status, filled by check_packet; read by the closure-claim rules.
declare -A story_status=()

# The story ID and epic shapes, for IDs in text that is not a packet path (a
# closure claim, a matrix row): lp_id_shape and lp_epic_shape of
# scripts/list-packets.sh, letter for letter (case_story_id_shape_one in
# tests/run.sh fails on any other spelling). story_cite_re further down stays
# US-[0-9]+ on purpose: it is not a story-ID reader but the shipped-file
# citation rule, which names this repository's own prefix.
STORY_ID_RE='[A-Za-z]+-[0-9]+'
EPIC_RE='E[0-9]+'

# The story ID of packet $1, as list-packets.sh --ids gave it, into SID (empty
# when its name has none).
story_id() { SID="${pk_id[$1]:-}"; }

# --- Scan every packet and workpad in one awk pass -----------------------------
# Process creation dominates the run time on Windows Git Bash, so the per-file
# facts come from one awk over all files, not several greps per packet. One
# line per file, fields split by \037 (a tab would let `read` merge an empty
# status field with its neighbour), in argument order (an empty file gets one too):
#   path, has '## Status', has '## Acceptance Criteria', status value
#   (first non-empty line after '## Status', all whitespace removed), 'files'
#   fence left open, '## Evidence' line starting "Pending" (outside fenced
#   blocks, after any bullet and emphasis), open deviation entry (workpads only).
# An open deviation is read as scripts/deviations.sh reads it: the status word is
# "open", whatever follows it, except the template placeholder "open | ratified".
# That report only warns about an entry it cannot read; this gate counts it. So an
# open status counts on any heading, on a line that starts like an entry, below an
# entry heading that is not ratified, and anywhere else in "## Deviations". Text in
# a comment or a fenced block counts only when the file ends with it still open.
# A 'files' fence is tracked on its own: other code blocks (```bash) must not
# close it.
#
# The same awk reads the other files the rules below need, after the packets:
# a mode before each file (m=b, an awk variable assignment) picks its reader.
# Their lines come after a line holding only \036, one per fact, tagged by the
# first character:
#   b, a   '<title>\t<status>' of an implemented item in HARNESS_BACKLOG.md, in
#          HARNESS_BACKLOG_ARCHIVE.md
#   r      '<line>\t<item>' of a ticked ROADMAP.md item
#   h      a decision record path HARNESS.md names, once per mention
#   m, s   a manifest heredoc line, a SCOUT_FILES entry of install-harness.sh
#   d      '<seeds>' at the ADOPTION.md seeds block, then each path in it
#   c      the line count of CLAUDE.md's managed block, when it has one
# A file awk cannot open is left out: its rule runs awk (or grep) on it alone,
# so the same tool reports it at the same point as before.
declare -A pk_status_h=() pk_ac_h=() pk_status=() pk_files_open=() pk_pending=() pk_open_dev=()
claims_b="" claims_a="" claims_r="" claude_n=""
harness_refs=() manifest_entries=() scout_files=() seed_lines=()
doc_args=()
doc_add() {  # $1 = mode, $2 = file
  if [ -f "$2" ] && [ -r "$2" ]; then doc_args+=("m=$1" "$2"); fi
}
doc_add b docs/HARNESS_BACKLOG.md
doc_add a docs/HARNESS_BACKLOG_ARCHIVE.md
doc_add r docs/ROADMAP.md
doc_add h docs/HARNESS.md
doc_add i scripts/install-harness.sh
doc_add d docs/ADOPTION.md
doc_add c CLAUDE.md
# awk cannot open the file, so this prints why; $1 = file.
doc_unreadable() { awk 1 "$1" > /dev/null; }
scan_files=()
for f in "${normal_stories[@]:-}"; do
  [ -n "$f" ] || continue
  scan_files+=("$f")
  [ -f "${f%.md}.workpad.md" ] && scan_files+=("${f%.md}.workpad.md")
done
for f in "${hr_execplans[@]:-}"; do
  [ -n "$f" ] || continue
  scan_files+=("$f")
  [ -f "${f%/*}/workpad.md" ] && scan_files+=("${f%/*}/workpad.md")
done
if [ "$(( ${#scan_files[@]} + ${#doc_args[@]} ))" -gt 0 ]; then
  {
    while IFS=$'\037' read -r p a b c d e g; do
      [ "$p" != $'\036' ] || break
      pk_status_h[$p]="$a"; pk_ac_h[$p]="$b"; pk_status[$p]="$c"
      pk_files_open[$p]="$d"; pk_pending[$p]="$e"; pk_open_dev[$p]="$g"
    done
    while IFS= read -r line; do
      v="${line#?}"
      case "$line" in
        b*) claims_b+="$v"$'\n' ;;
        a*) claims_a+="$v"$'\n' ;;
        r*) claims_r+="$v"$'\n' ;;
        h*) harness_refs+=("$v") ;;
        m*) manifest_entries+=("$v") ;;
        s*) scout_files+=("$v") ;;
        d*) seed_lines+=("$v") ;;
        c*) claude_n="$v" ;;
      esac
    done
  } < <(awk '
    # --- The other files, one reader per mode; dflush ends a file. ---
    function dflush() {
      if (pm == "b" || pm == "a") bflush()
      else if (pm == "r") rflush()
      else if (pm == "c" && cf) out[++no] = "c" (ck + 0)
    }
    function bflush(  s) {
      s = tolower(bst); gsub(/[*_]/, "", s)
      if (s ~ /^implemented/) out[++no] = pm btitle "\t" bst
      btitle = ""; bst = ""
    }
    function rflush() { if (rn) out[++no] = "r" rn "\t" ritem; rn = 0; ritem = "" }
    # A backlog or archived item whose "### Status" starts with "implemented",
    # in any case and through "**" or "_" emphasis. Fenced blocks are skipped.
    function backlog() {
      if ($0 ~ /^[[:space:]]*(\140\140\140|~~~)/) { xf = !xf; return }
      if (xf) return
      if ($0 ~ /^## /) { bflush(); bsec = ""; return }
      if ($0 ~ /^### /) { bsec = substr($0, 5); return }
      if (bsec == "Title" && NF && btitle == "") btitle = $0
      if (bsec == "Status" && NF) bst = (bst == "" ? $0 : bst " " $0)
    }
    # A ROADMAP item ticked "[x]" after a "-", "*", "+" or numbered bullet, with
    # its indented continuation lines. Fenced blocks are skipped.
    function roadmap() {
      if ($0 ~ /^[[:space:]]*(\140\140\140|~~~)/) { rflush(); xf = !xf; return }
      if (xf) return
      if ($0 ~ /^[[:space:]]*([-*+]|[0-9]+[.)])[[:space:]]+\[[ xX]\]/) {
        rflush()
        if ($0 ~ /^[[:space:]]*([-*+]|[0-9]+[.)])[[:space:]]+\[[xX]\]/) { rn = FNR; ritem = $0 }
        return
      }
      if ($0 ~ /^[[:space:]]+[^[:space:]]/ && rn) { ritem = ritem " " $0; return }
      rflush()
    }
    # Each decision record path, as grep -o finds them.
    function harness(  s) {
      s = $0
      while (match(s, /docs\/decisions\/[0-9][0-9][0-9][0-9]-[a-z0-9-]+\.md/)) {
        out[++no] = "h" substr(s, RSTART, RLENGTH)
        s = substr(s, RSTART + RLENGTH)
      }
    }
    # The manifest heredoc lines and the SCOUT_FILES entries of the installer.
    function installer(  s, nw, w, i) {
      if ($0 ~ /^SCOUT_FILES=\(/) {
        s = $0; sub(/^SCOUT_FILES=\(/, "", s); sub(/\).*$/, "", s)
        nw = split(s, w, " ")
        for (i = 1; i <= nw; i++) out[++no] = "s" w[i]
      }
      if ($0 ~ /^done <<.EOF.$/) { cap = 1; return }
      if (cap && $0 ~ /^EOF$/) { cap = 0; return }
      if (cap) out[++no] = "m" $0
    }
    # The first ```seeds block of ADOPTION.md, one trimmed path per line.
    function seeds(  s) {
      if (sdn) return
      if (sf2 && $0 ~ /^[ \t]*```/) { sdn = 1; return }
      if (sf2) { s = $0; sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); if (s != "") out[++no] = "d" s; return }
      if ($0 ~ /^[ \t]*```seeds[ \t]*$/) { sf2 = 1; out[++no] = "d<seeds>" }
    }
    # The lines after a HARNESS:BEGIN line, up to a HARNESS:END line.
    function claude() {
      if ($0 ~ /HARNESS:BEGIN/) { cc = 1; cf = 1; return }
      if ($0 ~ /HARNESS:END/) cc = 0
      if (cc) ck++
    }
    function doc() {
      if (pm == "b" || pm == "a") backlog()
      else if (pm == "r") roadmap()
      else if (pm == "h") harness()
      else if (pm == "i") installer()
      else if (pm == "d") seeds()
      else if (pm == "c") claude()
    }
    # --- Packets and workpads. ---
    function emit(i) {
      printf "%s\037%d\037%d\037%s\037%d\037%d\037%d\n", ARGV[i], sh[i], ah[i], sv[i], fo[i], pe[i], (od[i] || hid[i])
    }
    function isopen(l) {
      return l ~ /status:[ \t]*open[ \t]*\)/ || l ~ /\([ \t]*status[ \t]*:[ \t]*open([ \t]*$|[ \t]+[^| \t]|[^-a-z0-9_| \t])/
    }
    # The part of a line outside <!-- -->; inc carries an open comment over lines.
    # A <!-- after an odd number of backticks is inline code.
    function visible(s,   out, p, q, off, pre) {
      out = ""
      while (s != "") {
        if (inc) {
          p = index(s, "-->")
          if (!p) return out
          s = substr(s, p + 3); inc = 0
        } else {
          off = 0; q = 0
          while ((p = index(substr(s, off + 1), "<!--")) > 0) {
            q = off + p
            pre = substr(s, 1, q - 1)
            if (gsub(/\140/, "", pre) % 2 == 0) break
            off = q + 3; q = 0
          }
          if (!q) return out s
          out = out substr(s, 1, q - 1)
          s = substr(s, q + 4); inc = 1
        }
      }
      return out
    }
    # One workpad line, for od[k] and hid[k].
    function deviation(line,   l, t, c) {
      l = tolower(line)
      t = l; sub(/^[ \t]+/, "", t)
      if (dfence != "") {
        # The same character, at least as many, and nothing after them.
        if ((dfence == "~") ? (t ~ /^~+[ \t]*$/) : (t ~ /^\140+[ \t]*$/)) {
          sub(/[ \t]+$/, "", t)
          if (length(t) >= dflen) { dfence = ""; hid[k] = 0; return }
        }
        if (isopen(l)) hid[k] = 1
        return
      }
      if (!inc) {
        while (match(t, /^([-*+]|[0-9]+[.)])[ \t]+/)) t = substr(t, RLENGTH + 1)
        if (match(t, /^(\140\140\140+|~~~+)/)) {
          c = substr(t, 1, 1)
          if (c == "~" || index(substr(t, RLENGTH + 1), "\140") == 0) { dfence = c; dflen = RLENGTH; return }
        }
      }
      t = visible(l)
      if (!inc) hid[k] = 0
      else if (isopen(l)) hid[k] = 1
      if (t ~ /^#+([ \t]|$)/) {
        if (t ~ /^##?([ \t]|$)/) { insec = (t ~ /^##[ \t]+deviations?([^a-z]|$)/); entry = "" }
        else if (t ~ /^#+[ \t]+[*_]*(d|deviation)[ \t]*[0-9]/) entry = (t ~ /\([ \t]*status[ \t]*:[ \t]*ratified/) ? "ratified" : "unsettled"
        else if (t ~ /^###[ \t]/) entry = ""
        if (isopen(t)) od[k] = 1
      } else if (isopen(t)) {
        if (t ~ /^[ \t]*([-*+][ \t]+|[0-9]+[.)][ \t]+)?(#+[ \t]*)?[*_]*d(eviation[ \t]*)?[0-9]/) od[k] = 1
        else if (entry == "unsettled" || (insec && entry == "")) od[k] = 1
      }
    }
    FNR == 1 {
      dflush(); pm = m
      xf = 0; bsec = ""; btitle = ""; bst = ""; rn = 0; ritem = ""
      cap = 0; sf2 = 0; sdn = 0; cc = 0; cf = 0; ck = 0
      while (ARGV[k] != FILENAME) k++
      sf = 0; sdone = 0; infiles = 0; fence = 0; ev = 0
      wp = (FILENAME ~ /workpad\.md$/); inc = 0; dfence = ""; insec = 0; entry = ""
    }
    { sub(/\r$/, "") }
    pm != "" { doc(); next }
    {
      if ($0 ~ /^## Status/) sh[k] = 1
      if ($0 ~ /^## Acceptance Criteria/) ah[k] = 1
      if (!sdone) {
        if ($0 ~ /^## Status/) sf = 1
        else if (sf && NF) { v = $0; gsub(/[[:space:]]/, "", v); sv[k] = v; sdone = 1 }
      }
      if ($0 ~ /^```files/) infiles = 1
      else if (infiles && $0 ~ /^```/) infiles = 0
      fo[k] = infiles
      if (wp) deviation($0)
      if ($0 ~ /^[[:space:]]*(\140\140\140|~~~)/) fence = !fence
      else if (!fence) {
        if ($0 ~ /^## /) ev = ($0 ~ /^## Evidence/)
        else if (ev) {
          l = tolower($0)
          sub(/^[[:space:]]*([-*+]|[0-9]+[.)])?[[:space:]]*[*_]*/, "", l)
          if (l ~ /^pending([^a-z0-9]|$)/) pe[k] = 1
        }
      }
    }
    END {
      dflush()
      for (i = 1; i < ARGC && ARGV[i] !~ /^m=/; i++) emit(i)
      print "\036"
      for (i = 1; i <= no; i++) print out[i]
    }
  ' ${scan_files[@]+"${scan_files[@]}"} ${doc_args[@]+"${doc_args[@]}"})
fi

# --- Check one story packet ----------------------------------------------------
# $1 = packet file, $2 = workpad path, $3 = require_ac (1 for normal-lane story.md;
# 0 for high-risk execplan.md, whose acceptance criteria live in the workpad).
check_packet() {
  local f="$1" workpad="$2" require_ac="$3" st
  [ -f "$f" ] || return 0

  [ "${pk_status_h[$f]:-0}" -eq 1 ] || viol "$f: missing '## Status' — add the heading and a status value from docs/templates/story.md"
  if [ "$require_ac" -eq 1 ]; then
    [ "${pk_ac_h[$f]:-0}" -eq 1 ] || viol "$f: missing '## Acceptance Criteria' — add the section from docs/templates/story.md with at least one AC"
  fi

  st="${pk_status[$f]:-}"
  story_id "$f"
  [ -z "$SID" ] || story_status[$SID]="$st"
  if [ -z "$st" ]; then
    viol "$f: '## Status' has no value — put one status on the line below it (todo, in_progress, human_review, merging, rework, done, blocked)"
  elif ! [[ "$st" =~ $VALID_STATUS_RE ]]; then
    viol "$f: invalid status '$st' — use one of todo, in_progress, human_review, merging, rework, done, blocked (docs/HARNESS.md → State Machine)"
  fi

  # Workpad sibling is required only while a story is in_progress.
  if [ "$st" = "in_progress" ] && [ ! -f "$workpad" ]; then
    viol "$f: status is in_progress but workpad '$workpad' is missing — create it from docs/templates/story.workpad.md"
  fi

  # Declared Files fence, if present, must be closed (lenient — optional section).
  [ "${pk_files_open[$f]:-0}" -eq 0 ] || viol "$f: a '\`\`\`files' fence is not closed — add a closing \`\`\` line after the last declared file"

  # A done story must not carry an unratified (open) deviation in its workpad.
  if [ "$st" = "done" ] && [ -f "$workpad" ] && [ "${pk_open_dev[$workpad]:-0}" -eq 1 ]; then
    viol "$workpad: a '## Deviations' entry is still open on a done story — get it ratified and set '(status: ratified)', or move the story to blocked until it is"
  fi

  # From human_review on, no '## Evidence' line may start "Pending": the human
  # reviews the proof in the packet, and done needs all of it. Each hint names a
  # change docs/HARNESS.md → State Machine allows.
  if [ "${pk_pending[$f]:-0}" -eq 1 ]; then
    case "$st" in
      done) viol "$f: status is done but '## Evidence' still reads Pending — record the proof (commands, pushed range, CI run), or move the story to blocked until it is" ;;
      human_review) viol "$f: status is human_review but '## Evidence' still reads Pending — record the proof (validation commands and results), or move the story to rework" ;;
      merging) viol "$f: status is merging but '## Evidence' still reads Pending — record the proof (validation commands and results), or move the story to blocked until it is" ;;
    esac
  fi
}

for f in "${normal_stories[@]:-}"; do
  [ -n "$f" ] || continue
  check_packet "$f" "${f%.md}.workpad.md" 1
done
for f in "${hr_execplans[@]:-}"; do
  [ -n "$f" ] || continue
  check_packet "$f" "${f%/*}/workpad.md" 0
done

# --- One packet per story ID (L0) ------------------------------------------------
# Branches, workpads, matrix rows and commits name a story by its ID. An ID may
# repeat across epics, and between the top level and an epic, not within one.
declare -A id_owner=()
for f in "${normal_stories[@]:-}" "${hr_execplans[@]:-}"; do
  [ -n "$f" ] || continue
  story_id "$f"
  [ -n "$SID" ] || continue
  scope="${pk_epic[$f]:-}"
  if [ -n "${id_owner[$scope/$SID]:-}" ]; then
    viol "$f: story ID $SID is also used by ${id_owner[$scope/$SID]} — give this story the next free ID: rename its packet, workpad and branch"
  else
    id_owner[$scope/$SID]="$f"
  fi
done

# --- Closure claims must not run ahead of the story they name (L0) ------------
# $1 = where the claim is, $2 = claim text. A story ID with no packet is skipped.
# IDs are taken in byte order, each once, with bash builtins (no subprocess).
# An ID is STORY_ID_RE not preceded by a letter, digit or '_' (so "xUS-1" names
# no story and "fix BUG-2" names BUG-2).
check_claim() {
  local where="$1" rest="$2" id st i j
  local -a ids=()
  local -A seen=()
  while [[ "$rest" =~ (^|[^A-Za-z0-9_])($STORY_ID_RE) ]]; do
    id="${BASH_REMATCH[2]}"
    rest="${rest#*"${BASH_REMATCH[0]}"}"
    [ -z "${seen[$id]:-}" ] || continue
    seen[$id]=1
    i=${#ids[@]}
    while [ "$i" -gt 0 ] && [[ "${ids[i-1]}" > "$id" ]]; do
      ids[i]="${ids[i-1]}"; i=$((i - 1))
    done
    ids[i]="$id"
  done
  for j in "${ids[@]:-}"; do
    [ -n "$j" ] || continue
    st="${story_status[$j]:-}"
    if [ -z "$st" ] || [ "$st" = "done" ]; then continue; fi
    viol "$where names $j, which is $st — finish the story (status done) first, or withdraw the claim until then"
  done
}

# Backlog and archived items marked implemented, and ROADMAP items ticked [x]:
# the scan at the top read them (backlog and roadmap readers).
for bl in docs/HARNESS_BACKLOG.md docs/HARNESS_BACKLOG_ARCHIVE.md; do
  [ -f "$bl" ] || continue
  [ -r "$bl" ] || doc_unreadable "$bl"
  case "$bl" in *ARCHIVE*) claims="$claims_a" ;; *) claims="$claims_b" ;; esac
  [ -n "$claims" ] || continue
  while IFS=$'\t' read -r title text; do
    check_claim "$bl: '$title' is implemented but" "$text"
  done <<< "${claims%$'\n'}"
done

if [ -f docs/ROADMAP.md ]; then
  [ -r docs/ROADMAP.md ] || doc_unreadable docs/ROADMAP.md
  if [ -n "$claims_r" ]; then
    while IFS=$'\t' read -r line text; do
      check_claim "docs/ROADMAP.md:$line: ticked [x] but" "$text"
    done <<< "${claims_r%$'\n'}"
  fi
fi

# --- Decision records referenced in HARNESS.md must exist ----------------------
# Each once, in sort order (strcoll, as sort -u), from the scan at the top.
if [ -f docs/HARNESS.md ]; then
  [ -r docs/HARNESS.md ] || grep -c '' docs/HARNESS.md > /dev/null
  refs=()
  for ref in "${harness_refs[@]:-}"; do
    [ -n "$ref" ] || continue
    i=${#refs[@]} dup=0
    for r in "${refs[@]:-}"; do [ "$r" != "$ref" ] || { dup=1; break; }; done
    [ "$dup" -eq 0 ] || continue
    while [ "$i" -gt 0 ] && [[ "${refs[i-1]}" > "$ref" ]]; do
      refs[i]="${refs[i-1]}"; i=$((i - 1))
    done
    refs[i]="$ref"
  done
  for ref in "${refs[@]:-}"; do
    [ -n "$ref" ] || continue
    [ -f "$ref" ] || viol "docs/HARNESS.md references missing decision record '$ref' — restore the record, or fix the reference to an existing docs/decisions/ file"
  done
fi

# --- Install manifest ⇄ shipped skills drift (L0) -----------------------------
# Both directions: every file under a shipped skill's directory (SKILL.md and
# any other file, e.g. a references/*.md) must be in the manifest, and every
# manifest entry under .claude/skills/ must point to a file that exists.
# Proven by tests/run.sh case_manifest_skill_file_missing; CRLF handling by
# case_crlf_manifest_and_packet.
if [ -f scripts/install-harness.sh ]; then
  # manifest_entries and scout_files: the installer reader of the scan at the top.
  [ -r scripts/install-harness.sh ] || doc_unreadable scripts/install-harness.sh
  manifest_skills_dir_entries=()
  for me in "${manifest_entries[@]:-}"; do
    case "$me" in .claude/skills/*) manifest_skills_dir_entries+=("$me") ;; esac
  done

  # Every regular file below a skill folder, in sort order, as
  # `find .claude/skills -mindepth 2 -type f | sort` lists them: a symlink is
  # neither listed nor followed.
  actual_skill_files=()
  if [ ! -L .claude/skills ]; then
    shopt -s globstar dotglob nullglob
    for sf in .claude/skills/*/**; do
      [ -f "$sf" ] && [ ! -L "$sf" ] || continue
      rest="${sf#.claude/skills/}" dir=.claude/skills linked=0
      while [[ "$rest" == */* ]]; do
        dir="$dir/${rest%%/*}"; rest="${rest#*/}"
        if [ -L "$dir" ]; then linked=1; break; fi
      done
      [ "$linked" -eq 1 ] || actual_skill_files+=("$sf")
    done
    shopt -u globstar dotglob nullglob
  fi

  # Skills kept in this repository as reference only and never installed
  # downstream (retired skills). No file under their directory may be in the
  # manifest, and their files are exempt from the "must be in the manifest"
  # direction.
  local_only_skills=(
    .claude/skills/harness-git-land/SKILL.md
  )
  local_only_dirs=()
  for lo in "${local_only_skills[@]}"; do
    local_only_dirs+=("${lo%/SKILL.md}/")
  done

  for me in "${manifest_skills_dir_entries[@]:-}"; do
    [ -n "$me" ] || continue
    for lod in "${local_only_dirs[@]}"; do
      case "$me" in
        "$lod"*) viol "scripts/install-harness.sh: manifest ships local-only skill '$me' — remove it from the manifest heredoc, or drop the skill from local_only_skills in scripts/harness-check.sh if it should ship again" ;;
      esac
    done
  done

  declare -A in_manifest=()
  for me in "${manifest_skills_dir_entries[@]:-}"; do
    [ -n "$me" ] && in_manifest[$me]=1
  done

  for sf in "${actual_skill_files[@]:-}"; do
    [ -n "$sf" ] || continue
    is_local_only=0
    for lod in "${local_only_dirs[@]}"; do
      case "$sf" in "$lod"*) is_local_only=1 ;; esac
    done
    [ "$is_local_only" -eq 0 ] || continue
    [ -n "${in_manifest[$sf]:-}" ] \
      || viol "scripts/install-harness.sh: manifest is missing '$sf' (shipped but not installed downstream) — add it to the manifest heredoc in scripts/install-harness.sh, or add its skill to local_only_skills in scripts/harness-check.sh if it must not ship"
  done

  for me in "${manifest_skills_dir_entries[@]:-}"; do
    [ -n "$me" ] || continue
    [ -f "$me" ] || viol "scripts/install-harness.sh: manifest entry '$me' does not exist in this repo — remove the entry from the manifest heredoc, or restore the file"
  done

  # Every tracked file under scripts/ ships: it is a manifest source, a
  # SCOUT_FILES entry (installed with --with-scout), or listed here as never
  # installed downstream. Untracked files (__pycache__, editor swap files) are
  # not checked; outside a git work tree every file is.
  # Proven by tests/run.sh case_manifest_script_not_shipped.
  local_only_scripts=(
    scripts/install-harness.sh   # runs from this repository; it does not install itself
    scripts/wsl-gate.sh          # works around one Windows machine's handle leak; runs a rung inside WSL
  )
  [ -r scripts/install-harness.sh ] || doc_unreadable scripts/install-harness.sh
  declare -A script_ships=()
  for me in "${manifest_entries[@]:-}" "${local_only_scripts[@]}" "${scout_files[@]:-}"; do
    [ -n "$me" ] && script_ships[${me%%:*}]=1
  done
  # git ls-files fails outside a git work tree, where every file is listed.
  scripts_listed="$(exec git ls-files -- scripts 2>/dev/null)" \
    || scripts_listed="$(find scripts -type f 2>/dev/null | sort)"
  while IFS= read -r sf; do
    [ -n "$sf" ] || continue
    [ -n "${script_ships[$sf]:-}" ] \
      || viol "scripts/install-harness.sh: '$sf' is not installed downstream — add it to the manifest heredoc or SCOUT_FILES in scripts/install-harness.sh, or to local_only_scripts in scripts/harness-check.sh if it must not ship"
  done <<< "$scripts_listed"

  # Shipped files must not cite a numbered decision record: the installer ships
  # none, so every consumer would get a citation it cannot resolve. A seed entry
  # reads `src:dst`; the shipped content is `src`. CLAUDE.md is merged by marker,
  # so its HARNESS:BEGIN/END block, marker lines included, is scanned. The regex
  # avoids `\b` (not portable to BSD grep): it consumes one leading non-word char,
  # which cite_check trims. Which numbers count is proven by case_decision_citation
  # in tests/run.sh.
  decision_cite_re='(^|[^[:alnum:]_])(decisions/[0-9]+[-a-z0-9]*(\.md)?|(decisions?|adr)( record)?[ _#-]{0,2}[0-9]+)'
  cite_check() {  # $1 = file, $2 = line, $3 = match; the number is read with builtins
    local m="${3#[^[:alnum:]]}" num=""
    if [[ "$m" =~ [0-9]+ ]]; then num="${BASH_REMATCH[0]}"; fi
    [ "${#num}" -eq 4 ] || return 0
    case "$num" in 19??|20??) return 0 ;; esac
    viol "$1:$2: cites decision record '$m', which the installer does not ship — cite the docs/HARNESS.md section that states the rule instead"
  }
  # One grep over every shipped source, in manifest order. A source path holds
  # no ':' (the manifest splits `src:dst` on the first one), so each output line
  # splits as file, line, match. cite_grep keeps grep's exit code, which a
  # process substitution drops: 1 is no match, 2 or more a file grep could not
  # read, so the citation rules did not run in full (cite_unrun; the report
  # exits 2 when nothing else failed). Proven by case_citation_unreadable_file
  # in tests/run.sh.
  cite_unrun=0
  cite_grep() {  # grep "$@"; the output goes to cite_out
    local rc=0
    cite_out="$(grep "$@")" || rc=$?
    if [ "$rc" -ge 2 ]; then
      cite_unrun=1
      printf 'harness-check.sh: grep could not read a file the citation rules scan (exit %d, its message is above), so those rules did not run in full — make the file readable and run again\n' "$rc" >&2
    fi
    return 0
  }
  cite_srcs=()
  for me in "${manifest_entries[@]:-}"; do
    src="${me%%:*}"
    [ -n "$src" ] && [ -f "$src" ] || continue
    cite_srcs+=("$src")
  done
  # The managed block is found with cite_grep too, so an unreadable CLAUDE.md
  # sets cite_unrun instead of skipping the block unseen. With a block, CLAUDE.md
  # joins the greps of both rules as ./CLAUDE.md (no manifest source is spelled
  # so), after the shipped sources, and only its lines in the block count. An
  # unreadable one is read after the shipped sources, as its grep reports it.
  cb=0 ce=0 claude_arg=()
  cite_block() {
    cite_grep -nF -e '<!-- HARNESS:BEGIN -->' -e '<!-- HARNESS:END -->' CLAUDE.md
    while IFS=: read -r ln m; do
      [ -n "$ln" ] || continue
      case "$m" in *'<!-- HARNESS:BEGIN -->'*) [ "$cb" -gt 0 ] || cb="$ln" ;; esac
      case "$m" in *'<!-- HARNESS:END -->'*) if [ "$cb" -gt 0 ] && [ "$ce" -eq 0 ]; then ce="$ln"; fi ;; esac
    done <<< "$cite_out"
    if [ "$cb" -gt 0 ] && [ "$ce" -ge "$cb" ]; then claude_arg=(./CLAUDE.md); fi
  }
  if [ -f CLAUDE.md ] && [ -r CLAUDE.md ]; then cite_block; fi
  if [ "$(( ${#cite_srcs[@]} + ${#claude_arg[@]} ))" -gt 0 ]; then
    cite_grep -HnoiE "$decision_cite_re" ${cite_srcs[@]+"${cite_srcs[@]}"} ${claude_arg[@]+"${claude_arg[@]}"}
    while IFS=: read -r file ln m; do
      [ -n "$ln" ] || continue
      if [ "$file" != ./CLAUDE.md ]; then
        cite_check "$file" "$ln" "$m"
      elif [ "$ln" -ge "$cb" ] && [ "$ln" -le "$ce" ]; then
        cite_check CLAUDE.md "$ln" "$m"
      fi
    done <<< "$cite_out"
  fi
  if [ -f CLAUDE.md ] && [ ! -r CLAUDE.md ]; then cite_block; fi

  # Shipped files must not cite a story ID of this repository: a consumer has
  # its own stories, so the ID points at nothing there. Same files as the
  # decision rule above, plus SCOUT_FILES. The IDs in story_cite_examples are
  # the examples the templates and docs use, and pass. The leading char is
  # consumed as in decision_cite_re. Proven by case_story_id_citation in
  # tests/run.sh.
  story_cite_examples=" US-001 US-007 "
  story_cite_re='(^|[^[:alnum:]_])US-[0-9]+'
  story_cite_check() {  # $1 = file, $2 = line, $3 = match
    local id="${3#[^[:alnum:]]}"
    case "$story_cite_examples" in *" $id "*) return 0 ;; esac
    viol "$1:$2: cites story ID '$id' of this repository, which means nothing in a consumer repo — state the reason itself, or use an example ID (US-001, US-007)"
  }
  story_srcs=()
  for sf in "${cite_srcs[@]:-}" "${scout_files[@]:-}"; do
    [ -n "$sf" ] && [ -f "$sf" ] && story_srcs+=("$sf")
  done
  if [ "$(( ${#story_srcs[@]} + ${#claude_arg[@]} ))" -gt 0 ]; then
    cite_grep -HnoE "$story_cite_re" ${story_srcs[@]+"${story_srcs[@]}"} ${claude_arg[@]+"${claude_arg[@]}"}
    while IFS=: read -r file ln m; do
      [ -n "$ln" ] || continue
      if [ "$file" != ./CLAUDE.md ]; then
        story_cite_check "$file" "$ln" "$m"
      elif [ "$ln" -ge "$cb" ] && [ "$ln" -le "$ce" ]; then
        story_cite_check CLAUDE.md "$ln" "$m"
      fi
    done <<< "$cite_out"
  fi

  # Seed list (L0): the seeds are named once, in a ```seeds fenced block in
  # docs/ADOPTION.md ("Upgrading an Existing Install"). It must equal the
  # target of every `src:dst` manifest entry, both ways. The seeds reader of the
  # scan at the top gives a '<seeds>' line when it finds the block, then one
  # path per line. Proven by tests/run.sh case_seed_list_matches_manifest.
  if [ -f docs/ADOPTION.md ] && [ ! -r docs/ADOPTION.md ]; then doc_unreadable docs/ADOPTION.md; fi
  if [ "${seed_lines[0]:-}" != "<seeds>" ]; then
    viol "docs/ADOPTION.md: no \`\`\`seeds fenced block — add one under \"Upgrading an Existing Install\" listing the target of every src:dst entry in the scripts/install-harness.sh manifest, one path per line"
  else
    declare -A seed_in_doc=() seed_in_manifest=()
    for sp in "${seed_lines[@]:1}"; do seed_in_doc[$sp]=1; done
    for me in "${manifest_entries[@]:-}"; do
      case "$me" in *:*) seed_in_manifest[${me#*:}]=1 ;; esac
    done
    for me in "${manifest_entries[@]:-}"; do
      case "$me" in *:*) ;; *) continue ;; esac
      sp="${me#*:}"
      [ -n "${seed_in_doc[$sp]:-}" ] \
        || viol "docs/ADOPTION.md: seeds block is missing '$sp' (a src:dst entry in the scripts/install-harness.sh manifest) — add it to the \`\`\`seeds block"
    done
    for sp in "${seed_lines[@]:1}"; do
      [ -n "${seed_in_manifest[$sp]:-}" ] \
        || viol "docs/ADOPTION.md: seeds block names '$sp', which is not a src:dst entry in the scripts/install-harness.sh manifest — remove it from the \`\`\`seeds block, or make it a seed in the manifest"
    done
  fi
fi

# --- Skill frontmatter (L0) ----------------------------------------------------
# An agent finds a skill by its frontmatter. The Agent Skills format asks for a
# closed block with a 'description' and with a 'name' equal to the folder. A
# missing block or description fails: the agent cannot tell when to use the
# skill. Claude Code accepts a skill without a 'name' or with another one, so a
# project's own skill of that kind only warns. The lines are read with builtins
# and not parsed as YAML, which would be a new dependency: 'name' and
# 'description' are top-level keys, 'name' has its value on its line,
# 'description' on its line or on indented lines below it. Other YAML errors
# pass.

# The value of a 'key: value' line, into REPLY, without quotes or a comment.
fm_value() {
  REPLY="${1#*:}"
  REPLY="${REPLY#"${REPLY%%[![:space:]]*}"}"
  case "$REPLY" in
    \"*) REPLY="${REPLY#\"}"; REPLY="${REPLY%%\"*}" ;;
    \'*) REPLY="${REPLY#\'}"; REPLY="${REPLY%%\'*}" ;;
    \#*) REPLY="" ;;
    *) REPLY="${REPLY%%[[:space:]]#*}"; REPLY="${REPLY%"${REPLY##*[![:space:]]}"}" ;;
  esac
}
fm_block_re='^[>|][-+0-9]*$'  # '>' or '|' only opens a block
for sf in .claude/skills/*/SKILL.md; do
  [ -f "$sf" ] || continue
  folder="${sf%/SKILL.md}"; folder="${folder##*/}"
  n=0 closed=0 key="" name="" desc=""
  while IFS= read -r line || [ -n "$line" ]; do
    n=$((n + 1))  # the CR of a CRLF file counts as a space in every pattern below
    if [ "$n" -eq 1 ]; then
      [[ "${line#$'\xef\xbb\xbf'}" =~ ^---[[:space:]]*$ ]] || break
    elif [[ "$line" =~ ^---[[:space:]]*$ ]]; then
      closed=1; break
    elif [[ "$line" =~ ^(name|description):([[:space:]]|$) ]]; then
      key="${BASH_REMATCH[1]}"
      fm_value "$line"
      if [ "$key" = name ]; then
        name="$REPLY"
      elif [[ ! "$REPLY" =~ $fm_block_re ]]; then
        desc="$REPLY"
      fi
    elif [[ "$line" =~ ^[[:space:]]+[^[:space:]] ]]; then
      if [ "$key" = description ]; then desc+="$line"; fi
    elif [[ "$line" =~ ^[^[:space:]] ]]; then
      key=""
    fi
  done < "$sf"
  if [ "$closed" -eq 0 ]; then
    viol "$sf: no closed frontmatter block — make '---' the first line, add 'name: $folder' and 'description: <what it does and when to use it>', then close the block with a second '---' line"
    continue
  fi
  [ -n "$desc" ] || viol "$sf: frontmatter 'description' is missing or empty — add 'description: <what the skill does and when to use it>' between the '---' lines"
  [ -n "$name" ] || warn "$sf: frontmatter 'name' is missing or empty — add 'name: $folder' between the '---' lines; the Agent Skills format requires it."
  if [ -n "$name" ] && [ "$name" != "$folder" ]; then
    warn "$sf: frontmatter name '$name' differs from its folder '$folder' — set 'name: $folder', or rename the folder to match the name; the Agent Skills format requires them equal."
  fi
done

# --- Test matrix shape ---------------------------------------------------------
if [ -f docs/TEST_MATRIX.md ]; then
  has_matrix=0 has_header=0
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      '## Matrix'*) has_matrix=1 ;;
      '| Story | Contract |'*) has_header=1 ;;
    esac
  done < docs/TEST_MATRIX.md
  [ "$has_matrix" -eq 1 ]               || viol "docs/TEST_MATRIX.md: missing '## Matrix' section — restore the '## Matrix' heading above the table"
  [ "$has_header" -eq 1 ]               || viol "docs/TEST_MATRIX.md: matrix header row not found — restore the header row starting '| Story | Contract |'"
fi

# --- Rule budget (warn only, never a violation) --------------------------------
# Prose rules cost tokens on every agent run. Over-budget files print a `warn:`
# line for harness-gardener to act on; the exit code is unaffected so an adopting
# repo with a large existing skill does not go red on install. Only the managed
# HARNESS:BEGIN/END block of CLAUDE.md is counted, not the consumer's own content.
budget_or_default() {  # $1 = variable to set, $2 = env value, $3 = default, $4 = env name
  case "$2" in
    '') printf -v "$1" '%s' "$3" ;;
    *[!0-9]*) warn "$4='$2' is not a whole number; using $3." >&2; printf -v "$1" '%s' "$3" ;;
    *) printf -v "$1" '%s' "$2" ;;
  esac
}
# Declared here so a reader (and shellcheck) sees them; printf -v sets them.
budget_skill="" budget_claude_md="" budget_backlog=""
budget_or_default budget_skill "${HARNESS_BUDGET_SKILL:-}" 200 HARNESS_BUDGET_SKILL
budget_or_default budget_claude_md "${HARNESS_BUDGET_CLAUDE_MD:-}" 150 HARNESS_BUDGET_CLAUDE_MD
budget_or_default budget_backlog "${HARNESS_BUDGET_BACKLOG:-}" 800 HARNESS_BUDGET_BACKLOG

# Lines of every SKILL.md (skill_mds is listed at the top), counted as wc -l
# counts them: a last line without a newline is not counted.
for sf in "${skill_mds[@]:-}"; do
  [ -n "$sf" ] || continue
  skill_lines=()
  mapfile skill_lines < "$sf"
  n=${#skill_lines[@]}
  [ "$n" -eq 0 ] || [[ "${skill_lines[n-1]}" == *$'\n' ]] || n=$((n - 1))
  [ "$n" -le "$budget_skill" ] \
    || warn "$sf: $n lines, over budget ($budget_skill). Move detail to references/ or replace prose with a check (HARNESS_BUDGET_SKILL overrides)."
done

# Empty when CLAUDE.md has no managed block (the claude reader of the scan at
# the top).
n=""
if [ -f CLAUDE.md ]; then
  [ -r CLAUDE.md ] || doc_unreadable CLAUDE.md
  n="$claude_n"
fi
if [ -n "$n" ]; then
  [ "$n" -le "$budget_claude_md" ] \
    || warn "CLAUDE.md managed block: $n lines, over budget ($budget_claude_md). Demote prose rules to checks (HARNESS_BUDGET_CLAUDE_MD overrides)."
fi

if [ -f docs/HARNESS_BACKLOG.md ]; then
  # Counts newlines, as wc -l does: a last line without one is not counted.
  mapfile backlog_lines < docs/HARNESS_BACKLOG.md
  n=${#backlog_lines[@]}
  [ "$n" -eq 0 ] || [[ "${backlog_lines[n-1]}" == *$'\n' ]] || n=$((n - 1))
  [ "$n" -le "$budget_backlog" ] \
    || warn "docs/HARNESS_BACKLOG.md: $n lines, over budget ($budget_backlog). Move implemented and rejected items to docs/HARNESS_BACKLOG_ARCHIVE.md, leaving one index line each (HARNESS_BUDGET_BACKLOG overrides)."
fi

# --- Rung hooks keep their exec bit in git --------------------------------------
# validate.sh runs a rung hook directly. A hook committed from Windows is stored
# without the exec bit, which shows only in a Linux checkout, so the mode is read
# from the git index: `-x` says nothing on Windows. Mode 100644 is the defect. A
# symlink (120000) has no exec bit of its own: the file it points to decides.
#
# A pre-commit hook of a linked worktree exports GIT_DIR, and git then takes the
# current folder for the top of the worktree, so a harness in a subfolder found
# no hooks. Without GIT_DIR git finds the worktree from here. The exported
# GIT_INDEX_FILE stays, so the index of the commit in progress is read.
hook_git=(git -c core.quotePath=false)
if [ -n "${GIT_DIR:-}" ] && env -u GIT_DIR -u GIT_WORK_TREE git rev-parse --git-dir >/dev/null 2>&1; then
  hook_git=(env -u GIT_DIR -u GIT_WORK_TREE "${hook_git[@]}")
fi
if hook_index="$(exec "${hook_git[@]}" ls-files -s -- .harness/quick .harness/integration .harness/e2e .harness/platform .harness/release 2>/dev/null)"; then
  while read -r mode oid _ hook; do
    file="$hook"; link=""
    # Follow a link, and a link it points to; the bound stops a loop.
    for _ in 1 2 3 4 5 6 7 8; do
      [ "$mode" = 120000 ] || break
      dir=""; [[ "$file" != */* ]] || dir="${file%/*}/"
      link="$dir$(exec "${hook_git[@]}" cat-file blob "$oid" 2>/dev/null)"
      # A folder lists the files below it, which the exclude removes.
      read -r mode oid _ file <<< "$(exec "${hook_git[@]}" ls-files -s -- ":(literal)$link" ":(exclude)$link/*" 2>/dev/null)"
    done
    case "$mode" in
      100755) ;;
      100644)
        if [ "$file" = "$hook" ]; then
          viol "$hook: tracked by git without the exec bit, so validate.sh cannot run it in a Linux checkout — run 'git update-index --chmod=+x $hook' and commit it"
        else
          viol "$hook: a symlink to '$file', which git tracks without the exec bit, so validate.sh cannot run it in a Linux checkout — run 'git update-index --chmod=+x $file' and commit it"
        fi ;;
      *) [ -z "$link" ] || warn "$hook: a symlink git cannot follow to a tracked file (last target '$link'), so its exec bit was not checked — point it at a file that git tracks." ;;
    esac
  done <<< "$hook_index"
elif [ -e .git ]; then
  warn "git could not list the .harness/ hooks, so their exec bits were not checked — run 'git ls-files -s .harness' to see why."
fi

# --- Evidence of a presented story is as new as its code (warn only) ------------
# For each story in human_review: a declared file outside docs/ that changed after
# the commit that set human_review, while the workpad or the docs/TEST_MATRIX.md row
# is older than that change. Quiet for a file that another story declares and is
# working on, or has recorded in its workpad since. `done` stories are left out:
# later stories change their files all the time. validate.sh repeats these lines.
EV_STATUS='^[[:space:]]*human_review[[:space:]]*$'
# hook_git: the environment of a pre-commit hook of a linked worktree is fixed
# as for the hook check. --relative: paths from this folder, as declared, when
# the harness is in a subfolder of the repository.
# Each git call is `$(exec git ... 2>/dev/null)`: one process, where a function
# or a redirect inside $( ) costs one more.
# ev_prefix NAME TEXT: sets NAME to TEXT with F before each line; empty stays empty.
ev_prefix() {
  local -a lines=()
  local text=""
  if [ -n "$2" ]; then
    mapfile -t lines <<< "$2"
    printf -v text 'F%s\n' "${lines[@]}"
  fi
  printf -v "$1" '%s' "${text%$'\n'}"
}
ev_workpad() { case "$1" in */execplan.md) REPLY="${1%/*}/workpad.md" ;; *) REPLY="${1%.md}.workpad.md" ;; esac; }
ev_facts="" ev_rows="" ev_matrix=""
[ ! -f docs/TEST_MATRIX.md ] || ev_matrix=1
for f in "${!pk_status[@]}"; do
  [ "${pk_status[$f]}" = human_review ] || continue
  presented="$(exec "${hook_git[@]}" log -1 --format=%H -G "$EV_STATUS" -- "$f" 2>/dev/null)"
  [ -n "$presented" ] || continue   # no git, or not committed yet
  [ -z "$(exec "${hook_git[@]}" diff --name-only -G "$EV_STATUS" HEAD -- "$f" 2>/dev/null)" ] || continue   # being presented
  if [ -z "$ev_facts" ]; then
    # "D<packet>\037<declared file>" for every packet, bundle documents included.
    # The operand n=1 before the normal packets and n=0 before the bundle
    # documents tells the awk which is which (a bundle document is attributed to
    # its execplan.md), whatever the file is named: phase-2.md in a bundle is a
    # bundle document. Every path starts with docs/, so none reads as an
    # assignment.
    ev_files=(n=1)
    for q in "${normal_stories[@]:-}"; do [ -z "$q" ] || ev_files+=("$q"); done
    ev_files+=(n=0)
    for q in "${hr_execplans[@]:-}"; do [ -z "$q" ] || ev_files+=("${q%/*}"/*.md); done
    ev_facts="$(exec awk '
      FNR == 1 { f = 0; p = FILENAME; if (!n) sub(/[^\/]*$/, "execplan.md", p) }
      { sub(/[[:space:]]+$/, "") }
      /^```files/ { f = 1; next }
      /^```/ { f = 0 }
      f && NF && !/</ { printf "D%s\037%s\n", p, $0 }
    ' "${ev_files[@]}")"
    for q in "${!pk_status[@]}"; do
      ev_workpad "$q"; ev_facts+=$'\n'"S$q"$'\037'"${pk_status[$q]}"$'\037'"$REPLY"
    done
    ev_changed="$(exec "${hook_git[@]}" diff --name-only --relative --no-renames HEAD 2>/dev/null)"
    ev_untracked="$(exec "${hook_git[@]}" ls-files --others --exclude-standard 2>/dev/null)"
    ev_prefix ev_changed "$ev_changed${ev_changed:+${ev_untracked:+$'\n'}}$ev_untracked"
    ev_facts+=$'\nC\n'"$ev_changed"
    ev_rows="$(exec "${hook_git[@]}" diff -U0 --no-color --no-ext-diff HEAD -- docs/TEST_MATRIX.md 2>/dev/null)"
  fi
  story_id "$f"; epic="${pk_epic[$f]:-}"
  # The commits since: an L line, then git's lines with F before each; the awk
  # takes an "FC<sha>" line there back to "C<sha>".
  ev_log="$(exec "${hook_git[@]}" log --format='C%H' --name-only --relative --no-renames "$presented..HEAD" 2>/dev/null)"
  ev_prefix ev_log "$ev_log"
  ev_mlog="$(exec "${hook_git[@]}" log -p -U0 --no-color --no-ext-diff --format='C%H' "$presented..HEAD" -- docs/TEST_MATRIX.md 2>/dev/null)"
  # Age of a path: 0 = uncommitted, 1 = newest commit, and so on.
  msg="$(exec awk -F '\037' -v self="$f" -v id="$SID" -v epic="$epic" -v epic_re="$EPIC_RE" -v matrix="$ev_matrix" '
    function age(p) { return (p in seen) ? seen[p] : 1e9 }
    function covered(f,  q) {
      for (q in status) {
        if (q == self || !((q, f) in decl)) continue
        if (status[q] ~ /^(in_progress|rework)$/ || age(pad[q]) <= age(f)) return 1
      }
      return 0
    }
    { sub(/\r$/, "") }
    !rows && !lg && $0 == "L" { lg = 1; next }
    lg && !rows && /^FC[0-9a-f]+$/ && length($0) >= 42 { $0 = substr($0, 2) }
    !rows && /^D/ { p = substr($1, 2); decl[p, $2] = 1; if (p == self) own[++n] = $2; next }
    !rows && /^S/ { p = substr($1, 2); status[p] = $2; pad[p] = $3; next }
    !rows && /^F./ { p = substr($0, 2); if (!(p in seen)) seen[p] = now; next }
    $0 == "M" { rows = 1; now = 0; next }
    /^C/ { if (!rows) { if ($0 != "C") order[$0] = ++now; else now = 0 } else now = order[$0]; next }
    rows && /^[-+]\|/ && row == "" {
      split($0, cell, "|")
      if (cell[2] !~ ("(^|[^A-Za-z0-9])" id "([^0-9]|$)")) next
      if (epic != "" && cell[2] ~ epic_re && cell[2] !~ (epic "([^0-9]|$)")) next
      row = now
    }
    END {
      for (i = 1; i <= n; i++) {
        f = own[i]
        if (f ~ /^docs\// || !(f in seen) || done[f]++ || covered(f)) continue
        w = (age(pad[self]) > age(f)); r = (matrix && (row == "" || row > age(f)))
        if (!w && !r) continue
        if (w) oldpad = 1
        if (r) oldrow = 1
        if (++k <= 3) list = list (k > 1 ? ", " : "") f
      }
      if (!k) exit
      if (k > 3) list = list " and " (k - 3) " more"
      print list " changed after its " (oldpad ? "workpad" : "") (oldpad && oldrow ? " and its " : "") (oldrow ? "docs/TEST_MATRIX.md row" : "")
    }
  ' <<< "$ev_facts"$'\nL\n'"$ev_log"$'\nM\n'"$ev_rows"$'\n'"$ev_mlog")"
  [ -z "$msg" ] || warn "evidence: $f: in human_review, but $msg — renew what is out of date and say so to the human, whose earlier check covers the old code, or move the story to rework."
done

# --- Report --------------------------------------------------------------------
printf '\n'
if [ "$violations" -eq 0 ]; then
  if [ "${cite_unrun:-0}" -eq 1 ]; then
    printf 'harness-check.sh: no violations, but the citation rules could not read every file (see above), so the check did not run in full\n' >&2
    exit 2
  fi
  ok "harness-check passed — $packet_count story packet(s) validated, no violations."
  exit 0
fi
printf 'harness-check FAILED with %d violation(s).\n' "$violations" >&2
exit 1
