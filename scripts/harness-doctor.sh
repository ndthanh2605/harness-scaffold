#!/usr/bin/env bash
#
# scripts/harness-doctor.sh — is this Harness install healthy?
#
# Read-only report: it lists each install problem with a fix, and writes nothing
# in the repository. It runs on demand (after an install, an update, or when a
# rung or a story fails for no clear reason), not on every rung: the gate is
# scripts/harness-check.sh, which this does not repeat.
#
# Checks, relative to the repository root (the parent of this script's dir):
#   hooks     each rung hook .harness/<rung> that exists is executable and has
#             LF line endings; each rung that an unfinished story packet expects
#             as proof (`validate.sh <rung>` in its `## Validation`) has a hook.
#             A hook whose only command prints a `skip` line opts its rung out:
#             it is listed, not counted as a problem.
#   workpads  each workpad has its story packet.
#   skills    each repository path a skill names in backticks exists.
#   drift     only with --source: the installer of that harness clone, run as
#             `--update --dry-run`, names the managed files that are missing,
#             out of date, or edited by the project, and files the harness no
#             longer ships.
#
# Output: one `problem: <what is wrong> — <what to do>` line per problem, one
# `opt-out: rung '<rung>' (.harness/<rung>): <reason>` line per opted-out rung
# (`no reason` for a bare `skip`), `note:` lines for what was not checked, then
# a summary line.
#
# Exit codes: 0 no problem found; 1 one or more problems; 2 could not run (wrong
# usage, no Harness install here, or the drift check failed to run).
#
# Shell conventions: scripts/README.md (bash 3.2).
#
set -uo pipefail
export LC_ALL=C

usage() {
  cat <<'EOF'
Usage: bash scripts/harness-doctor.sh [--source <harness clone>]

Read-only health check of the Harness install in this repository. Lists each
problem with a fix: a rung hook that is not executable, has CRLF line endings,
or is missing for a rung an unfinished story expects; a workpad with no story
packet; a skill that names a file that does not exist. Also lists each rung
whose hook opts it out (its only command prints a skip line), with the reason.

  --source <dir>  Also check the managed files against the harness at <dir>
                  (best a full git clone; a relative <dir> is read from the
                  current folder): its installer runs as
                  `--update --dry-run`, which writes nothing here, and names
                  files that are missing, out of date, edited by this
                  project, or no longer shipped.
  -h, --help      Show this help.

Exit 0 when no problem is found, 1 when one is, 2 when it could not run.
EOF
}

die() {
  printf 'harness-doctor.sh: %s\n' "$1" >&2
  exit 2
}

source_dir=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --source)
      [ "$#" -ge 2 ] && [ -n "$2" ] || { usage >&2; die "--source needs a directory"; }
      source_dir="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown argument '$1'" ;;
  esac
done

# A relative --source is read from the folder the command was run in, so it is
# made absolute before the root lookup changes folder.
if [ -n "$source_dir" ]; then
  # cd -- - would mean $OLDPWD, so a leading - is read as a folder name.
  case "$source_dir" in -*) source_dir="./$source_dir" ;; esac
  [ -d "$source_dir" ] || die "--source '$source_dir' is not a directory"
  source_dir="$(CDPATH='' cd -- "$source_dir" && pwd)" || die "cannot enter --source '$source_dir'"
fi

case "$0" in */*) CDPATH='' cd -- "${0%/*}/.." ;; *) cd .. ;; esac || die "cannot find the repository root"
ROOT="$PWD"
[ -f docs/HARNESS.md ] \
  || die "no Harness install in $ROOT (no docs/HARNESS.md) — install it first with install-harness.sh"

if [ -n "$source_dir" ]; then
  [ -f "$source_dir/scripts/install-harness.sh" ] \
    || die "--source '$source_dir' has no scripts/install-harness.sh — give the folder of a harness clone"
fi

problems=0
problem() {
  printf 'problem: %s\n' "$1"
  problems=$((problems + 1))
}

# --- hooks -----------------------------------------------------------------------
# optout_reason <hook>: prints the reason (or "no reason") when the hook is an
# opt-out (.harness/README.md, "The honest-unconfigured rule"), else exits 1.
# The hook is read, never run, so this mirrors validate.sh only for one plain
# shape: a single `echo`, `printf` or `exec echo` of literal words whose output
# is one `skip` or `skip: <reason>` line. Blank lines, comments, `:`, `set` (no
# trace option), `trap ... ERR` and a last `exit` or `exit 0` are not commands;
# on the command line a `>&2`, `; exit 0`, `&& exit 0` or comment may follow.
# Anything else (another command, an expansion, a pipe, another redirect, a
# printf format other than none or `%s\n`) is not reported: a missed opt-out is
# better than a false one.
optout_reason() {
  awk '
    function no() { bad = 1; exit 1 }
    function trim_ws(t) { sub(/^[[:space:]]+/, "", t); return t }
    # A tail after the command words: "" when it is only a comment.
    function drop_comment(t) { t = trim_ws(t); return (t ~ /^#/) ? "" : t }
    {
      sub(/\r$/, ""); line = trim_ws($0); sub(/[[:space:]]+$/, "", line)
      if (line == "" || line ~ /^#/) next
      if (line ~ /^:([[:space:]]*;)?([[:space:]]+#.*)?$/) next
      if (line ~ /^set[[:space:]]/ && line !~ /[;&|<>`$]/ && line !~ /(^|[[:space:]])[-+][[:alpha:]]*[xv]/ && line !~ /xtrace|verbose/) next
      if (line ~ /^trap[[:space:]].*[[:space:]]ERR$/) next
      if (line ~ /^exit([[:space:]]+0)?([[:space:]]*;)?([[:space:]]+#.*)?$/) { ended = 1; next }
      if (ended || cmd != "") no()
      cmd = line
    }
    END {
      if (bad || cmd == "") exit 1
      s = cmd
      if (s ~ /^exec[[:space:]]/) s = trim_ws(substr(s, 5))
      if (s ~ /^echo([[:space:]]|$)/) { prog = "echo"; s = substr(s, 5) }
      else if (s ~ /^printf[[:space:]]/) { prog = "printf"; s = substr(s, 7) }
      else exit 1
      # The words: quotes, a backslash escape; no expansion and no glob.
      nw = 0; i = 1; L = length(s); dq = "\""; bs = "\\"
      while (1) {
        while (i <= L && substr(s, i, 1) ~ /[ \t]/) i++
        if (i > L) break
        c = substr(s, i, 1)
        if (c == "#" || index(";&|<>()", c)) break
        ws = i; w = ""; bare = 1
        while (i <= L) {
          c = substr(s, i, 1)
          if (c ~ /[ \t]/ || index(";&|<>()", c)) break
          if (c == "\047") {
            j = index(substr(s, i + 1), "\047"); if (!j) exit 1
            w = w substr(s, i + 1, j - 1); i += j + 1; bare = 0; continue
          }
          if (c == dq) {
            i++; bare = 0
            while (1) {
              if (i > L) exit 1
              c = substr(s, i, 1)
              if (c == dq) { i++; break }
              if (c == "$" || c == "`") exit 1
              if (c == bs && index(dq bs "$`", substr(s, i + 1, 1))) { w = w substr(s, i + 1, 1); i += 2; continue }
              w = w c; i++
            }
            continue
          }
          if (c == bs) { if (i == L) exit 1; w = w substr(s, i + 1, 1); i += 2; bare = 0; continue }
          if (index("$`*?[{~!", c)) exit 1
          w = w c; i++
        }
        # 1>&2: digits right before a redirect are its file descriptor.
        if (bare && w ~ /^[0-9]+$/ && i <= L && index("<>", substr(s, i, 1))) { i = ws; break }
        word[++nw] = w
      }
      t = drop_comment(substr(s, i))
      if (match(t, /^(1?>&2|2>&1)/)) {
        t = substr(t, RLENGTH + 1); if (t != "" && t !~ /^[[:space:];&]/) exit 1
        t = drop_comment(t)
      }
      if (match(t, /^(&&|;)[[:space:]]*exit/)) {
        t = substr(t, RLENGTH + 1)
        if (match(t, /^[[:space:]]+0/)) t = substr(t, RLENGTH + 1)
        if (t != "" && t !~ /^[[:space:];]/) exit 1
        t = drop_comment(t)
      }
      if (t ~ /^;/) t = drop_comment(substr(t, 2))
      if (t != "") exit 1
      # What the command prints.
      out = ""
      if (prog == "echo") {
        k = 1
        if (k <= nw && word[k] == "-n") k++
        if (k <= nw && word[k] ~ /^-/) exit 1
        for (; k <= nw; k++) {
          if (index(word[k], bs)) exit 1
          out = out (out == "" ? "" : " ") word[k]
        }
      } else {
        if (nw < 1 || word[1] ~ /^-/) exit 1
        # The format once, its %s filled in order from the other words.
        f = word[1]; a = 2
        while (match(f, /[%\\]/)) {
          e = substr(f, RSTART + 1, 1); out = out substr(f, 1, RSTART - 1)
          if (substr(f, RSTART, 1) == "%") {
            if (e == "%") e = "%"; else if (e == "s" && a <= nw) e = word[a++]; else exit 1
          } else if (e == "n") e = "\n"; else if (e == "t") e = "\t"; else if (e != bs) exit 1
          out = out e; f = substr(f, RSTART + 2)
        }
        out = out f
        if (a != nw + 1) exit 1
      }
      # As validate.sh reads it: one non-blank line, after leading blanks.
      out = trim_ws(out)
      p = index(out, "\n")
      if (p) { rest = substr(out, p); out = substr(out, 1, p - 1); if (rest ~ /[^[:space:]]/) exit 1 }
      sub(/[[:space:]]+$/, "", out)
      if (out != "skip" && out !~ /^skip:/) exit 1
      sub(/^skip:?/, "", out); out = trim_ws(out)
      print (out == "" ? "no reason" : out)
    }
  ' "$1"
}

# validate.sh runs a hook only when [ -x ] holds; a CRLF shebang cannot start in a
# Linux checkout. A hook that git tracks without the exec bit is harness-check's.
rungs="quick integration e2e platform release"
for rung in $rungs; do
  hook=".harness/$rung"
  [ -f "$hook" ] || continue
  [ -x "$hook" ] \
    || problem "$hook is not executable, so validate.sh $rung cannot run it — run 'chmod +x $hook', then 'git update-index --chmod=+x $hook' once git tracks it, and commit"
  first=""
  IFS= read -r first < "$hook" || true
  case "$first" in
    *$'\r') problem "$hook has CRLF line endings, so it cannot run in a Linux checkout — convert it to LF and commit (docs/ADOPTION.md, \"Line Endings and the Exec Bit\")" ;;
  esac
  case "$first" in *$'\r') continue ;; esac
  [ -x "$hook" ] || continue
  reason="$(optout_reason "$hook")" \
    && printf "opt-out: rung '%s' (%s): %s\n" "$rung" "$hook" "$reason"
done

# Story packets and workpads, by the rule every harness script shares
# (scripts/list-packets.sh): normal-lane packets at the root of docs/stories/ or
# of an epic folder, high-risk execplan.md files, and the workpads beside them.
packets=() workpads=()
listed="$(bash scripts/list-packets.sh --all)" \
  || die "could not list the story packets with scripts/list-packets.sh — restore it from the harness (install-harness.sh --update)"
while IFS= read -r p; do
  case "$p" in
    '') ;;
    *.workpad.md|*/workpad.md) workpads+=("$p") ;;
    *) packets+=("$p") ;;
  esac
done <<< "$listed"

# One line per unfinished packet and rung it expects: "<packet> <rung>".
if [ "${#packets[@]}" -gt 0 ]; then
  while read -r p rung; do
    [ -n "$rung" ] || continue
    [ -e ".harness/$rung" ] \
      || problem "$p expects 'validate.sh $rung' as proof, but .harness/$rung does not exist, so that rung fails — add the hook (see .harness/$rung.example), or change the story's ## Validation"
  done < <(awk '
    function flush(   r) {
      if (file != "" && status != "done") for (r in want) print file, r
      split("", want)
    }
    FNR == 1 { flush(); file = FILENAME; status = ""; sec = "" }
    { sub(/\r$/, "") }
    /^## / { sec = $0; sub(/[[:space:]]+$/, "", sec); next }
    sec == "## Status" && status == "" && $0 !~ /^[[:space:]]*(<!--|$)/ {
      status = $0; gsub(/[[:space:]`*]/, "", status)
    }
    sec == "## Validation" {
      line = $0
      while (match(line, /validate\.sh (integration|e2e|platform|release)/)) {
        want[substr(line, RSTART + 12, RLENGTH - 12)] = 1
        line = substr(line, RSTART + RLENGTH)
      }
    }
    END { flush() }
  ' "${packets[@]}")
fi

# --- workpads --------------------------------------------------------------------
for w in "${workpads[@]:-}"; do
  case "$w" in
    '') ;;
    */workpad.md)
      [ -f "${w%/workpad.md}/execplan.md" ] \
        || problem "$w has no story packet (${w%/workpad.md}/execplan.md) — restore the execplan, or delete the folder if the story was dropped" ;;
    *)
      [ -f "${w%.workpad.md}.md" ] \
        || problem "$w has no story packet (${w%.workpad.md}.md) — restore the packet, or delete the workpad if the story was dropped" ;;
  esac
done

# --- skills ----------------------------------------------------------------------
# A path in backticks that starts at a top folder of the install, or a
# `references/...` path of the skill's own folder. Placeholders (<ID>, *, ...)
# are not paths. Files the project opts into are not required: one with a
# .example beside it, and a .harness/ file with no extension (a rung hook or a
# one-line setting a human writes), as the installer ships none of those.
skill_files=()
for f in .claude/skills/*/SKILL.md .claude/skills/*/references/*.md; do
  [ -f "$f" ] && skill_files+=("$f")
done
if [ "${#skill_files[@]}" -gt 0 ]; then
  while IFS=$'\t' read -r f path; do
    [ -n "$path" ] || continue
    case "$path" in
      references/*) target="${f%%/references/*}"; target="${target%/SKILL.md}/$path" ;;
      *) target="$path" ;;
    esac
    [ -e "$target" ] && continue
    [ -e "$target.example" ] && continue
    # A folder (trailing /) is the project's to create, e.g. docs/stories/epics/;
    # the installer restores files only.
    case "$target" in */) continue ;; esac
    case "$target" in .harness/*/*|.harness/*.*) ;; .harness/*) continue ;; esac
    problem "$f names '$path', which does not exist — restore it (install-harness.sh --update brings back a managed file), or fix the skill"
  done < <(awk '
    { sub(/\r$/, ""); line = $0
      while (match(line, /`[^`]+`/)) {
        tok = substr(line, RSTART + 1, RLENGTH - 2)
        line = substr(line, RSTART + RLENGTH)
        if (tok ~ /^(scripts|docs|\.harness|\.claude|references)\/[A-Za-z0-9._\/-]+$/ && tok !~ /\.\.\./ && !seen[FILENAME "\t" tok]++)
          print FILENAME "\t" tok
      }
    }
  ' "${skill_files[@]}")
fi

# --- drift -----------------------------------------------------------------------
if [ -z "$source_dir" ]; then
  printf 'note: managed files were not compared with the harness — rerun with --source <a full git clone of the harness> to check them\n'
else
  # --yes: in a terminal the installer would ask for the target and wait.
  out="$(bash "$source_dir/scripts/install-harness.sh" --directory "$ROOT" --update --dry-run --yes 2>&1)" \
    || die "the drift check could not run: $(printf '%s\n' "$out" | tail -n 1)"
  edited=$'\n'
  while IFS= read -r line; do
    case "$line" in "edited   "*) edited="$edited${line#edited   }"$'\n' ;; esac
  done <<< "$out"
  fix="run 'bash $source_dir/scripts/install-harness.sh --directory $ROOT --update' (it backs up each file it replaces)"
  while IFS= read -r line; do
    line="${line%$'\r'}"
    case "$line" in
      "create   "*)
        problem "${line#create   } is missing from the install — $fix" ;;
      "update   "*)
        f="${line#update   }"; f="${f% (backup first)}"
        case "$edited" in
          *$'\n'"$f"$'\n'*) problem "$f holds edits of this project that the harness version does not have — move them to a file the harness does not manage, then $fix" ;;
          *) problem "$f is out of date with the harness at $source_dir — $fix" ;;
        esac ;;
      "merge    "*)
        f="${line#merge    }"; f="${f%% (*}"
        problem "the managed block of $f is out of date — $fix" ;;
      "retired  "*)
        problem "${line#retired  } is no longer shipped by the harness — delete it if this project does not use it" ;;
    esac
  done <<< "$out"
  case "$out" in
    *"cannot tell which of the replaced files"*)
      printf 'note: %s is not a full git clone, so files edited by this project are not told apart from out-of-date ones\n' "$source_dir" ;;
  esac
fi

if [ "$problems" -gt 0 ]; then
  printf 'harness-doctor: %d problem(s) found.\n' "$problems"
  exit 1
fi
printf 'harness-doctor: no problems found.\n'
