#!/usr/bin/env bash
#
# tests/script-conventions.sh — the shell conventions of scripts/README.md, as a
# check. Repo-local: run by .harness/quick, never installed downstream.
#
# Usage: bash tests/script-conventions.sh [<root>]
#   <root>  the repository to check (default: the parent of this script's dir)
#
# Checks scripts/*.sh and .harness/*.example, skipping comment lines:
#   process  no `$(dirname` or `$(basename`, also with blanks after `$(` or in
#            backticks: ${p%/*} and ${p##*/} start no process.
#   cdpath   a `cd` into the folder of `$0` is written `CDPATH='' cd -- …`: with
#            CDPATH exported, a bare `cd scripts/..` may enter another folder
#            and print its name. Options before `--`, `pushd`, and a lookup of
#            `${BASH_SOURCE[0]}` in place of `$0` count too.
#   bash32   a file with the line `# Shell conventions: scripts/README.md (bash 3.2).`
#            claims bash 3.2, so it uses no syntax of bash 4 or later. The
#            `read` rules skip quoted strings and a trailing comment.
#   comment  a comment (whole-line or trailing) in a common wording of the
#            process rules (`slow on Git Bash`, `$(exec ...` `one process`,
#            `costs a fork more` or `of its own`, `one process fewer`):
#            scripts/README.md states them once, so the comment says only what
#            is particular to its site. A `#` that starts a line or follows a
#            blank counts; a line of a here-doc is read as code, not skipped.
#
# Output: one `<file>:<line>: <what> — <fix>` line per finding, then an `ok:`
# line or the count. Exit 0 clean, 1 one or more findings, 2 could not run
# (wrong usage, or no scripts/ folder in <root>), so nothing was checked.
#
set -uo pipefail
export LC_ALL=C

CLAIM='Shell conventions: scripts/README.md (bash 3.2)'
COMMENT_RE='^[[:space:]]*#'
PROCESS_RE='([$][(]|`)[[:space:]]*(dirname|basename)([^[:alnum:]_-]|$)'
# A comment starts a line or follows a blank, so `${#` is not one.
COSTRULE_RE='(^|[[:space:]])#.*((slow|cost|dominates)[^.]* on (Windows )?Git Bash|[$][(]exec .*one process|costs? (a|one) (fork|process) (more|of its own)|costs? one more process|(one|a) (process|fork) fewer)'
# A cd or pushd, options and `--` allowed, whose argument starts with $0,
# ${0...} or ${BASH_SOURCE...}; `CDPATH='' cd` and `CDPATH='' pushd` are masked
# first.
ROOTCD_RE='(^|[^[:alnum:]_])(cd|pushd)([[:space:]]+-[[:alpha:]]+)*([[:space:]]+--)?[[:space:]]+"?[$][{]?(0|BASH_SOURCE)([^[:alnum:]_]|$)'

# Syntax of bash 4 or later: a label, the regex (ERE) that finds it, and
# `strip` when the regex is matched against the line with its quoted strings and
# trailing comment removed (see strip_code).
LABELS=() RES=() STRIPS=()
add() { LABELS+=("$1"); RES+=("$2"); STRIPS+=("${3:-}"); }
add 'declare/local -A, -n, -g, -l or -u' '(declare|local|typeset)[[:space:]]+-[[:alpha:]]*[Agnlu]'
add 'mapfile or readarray' '(^|[^[:alnum:]_-])(mapfile|readarray)([^[:alnum:]_-]|$)'
add 'coproc' '(^|[^[:alnum:]_-])coproc([^[:alnum:]_-]|$)'
add "case modification \${v,,} or \${v^^}" '[$][{][[:alnum:]_]+([[][^]]*[]])?[,^]'
add 'the |& pipe' '[|]&'
add 'the &>> redirection' '&>>'
add 'the ;;& or ;& case terminator' ';;&|;&[[:space:]]*$'
add "printf %(...)T" "printf[[:space:]]+(-v[[:space:]]+[[:alnum:]_]+[[:space:]]+)?[\"'][^\"']*%[(]"
add 'a negative array subscript' '[$][{][[:alnum:]_]+[[]-[0-9]'
add "a \${v@Q} transformation" '[$][{][[:alnum:]_]+([[][^]]*[]])?@[QEPAaKkUuL][}]'
add 'a {fd}> named descriptor' '(^|[^$[:alnum:]_])[{][[:alnum:]_]+[}][<>]'
add 'wait -n' '(^|[^[:alnum:]_-])wait[[:space:]]+-n'
add 'BASHPID, EPOCHREALTIME or EPOCHSECONDS' '[$][{]?(BASHPID|EPOCHREALTIME|EPOCHSECONDS)'
add 'shopt globstar' 'shopt[[:space:]]+-s[[:space:]].*globstar'
add 'shopt lastpipe' 'shopt[[:space:]]+-s[[:space:]].*lastpipe'
# Inside the test a ] is passed over only when no blank or ] follows it
# (${a[0]}), so the match stops at the test's own closing ] or ]].
add 'the -v test of [[ ]], [ ] or test' '(^|[[:space:];&|(!])([[][[]?|test)[[:space:]]+(([^]]|[]][^][:space:]])*[[:space:]](&&|[|][|]|-a|-o)[[:space:]]+)?(![[:space:]]+)?-v[[:space:]]'
add 'read -N or read -i' '(^|[^[:alnum:]_-])read([[:space:]]+[^[:space:];|&<>()]+)*[[:space:]]+-[[:alpha:]]*[Ni]' strip
add 'a fractional read -t timeout' '(^|[^[:alnum:]_-])read([[:space:]]+[^[:space:];|&<>()]+)*[[:space:]]+-[[:alpha:]]*t[[:space:]]*[0-9]*[.][0-9]' strip
add 'a zero-padded {01..10} range' '[{]-?0[0-9]+[.][.]-?[0-9]|[{]-?[0-9]+[.][.]-?0[0-9]'
add 'a {a..b..step} range' '[{]-?[[:alnum:]]+[.][.]-?[[:alnum:]]+[.][.]-?[0-9]+[}]'
add "a negative length \${v:0:-1}" '[$][{][[:alnum:]_]+([[][^]]*[]])?:[^:}]*:[[:space:]]*-'

# REPLY = $1 with each quoted string emptied and a trailing comment cut off.
# Outside quotes `\X` is kept as a pair; inside "..." and $'...' a backslash
# escapes the next character. A `#` starts a comment only at the start or after
# a blank, and not inside an open `${`. An unclosed quote keeps the rest of the
# line, so the rules still see it.
strip_code() {
  local s="$1" out="" c q i=0 j n="${#1}" depth=0 ansi
  while [ "$i" -lt "$n" ]; do
    c="${s:i:1}"
    case "$c" in
      "\\") out="$out${s:i:2}" i=$((i + 2)); continue ;;
      '"'|"'")
        ansi=""
        if [ "$c" = "'" ]; then case "$out" in *'$') ansi=1 ;; esac; fi
        j=$((i + 1))
        while [ "$j" -lt "$n" ]; do
          q="${s:j:1}"
          if [ "$q" = "$c" ]; then break; fi
          if [ "$q" = "\\" ] && { [ "$c" = '"' ] || [ -n "$ansi" ]; }; then j=$((j + 1)); fi
          j=$((j + 1))
        done
        if [ "$j" -ge "$n" ]; then out="$out${s:i}"; break; fi
        out="$out$c$c" i=$((j + 1)); continue ;;
      '#')
        if [ "$depth" -eq 0 ]; then
          case "$out" in ''|*[[:space:]]) break ;; esac
        fi ;;
      '{') case "$out" in *'$') depth=$((depth + 1)) ;; esac ;;
      '}') if [ "$depth" -gt 0 ]; then depth=$((depth - 1)); fi ;;
    esac
    out="$out$c" i=$((i + 1))
  done
  REPLY="$out"
}

found=0
viol() { printf '%s\n' "$1"; found=$((found + 1)); }
cannot_run() { printf 'script-conventions.sh: %s\n' "$1" >&2; exit 2; }

if [ $# -gt 1 ]; then cannot_run "usage: bash tests/script-conventions.sh [<root>]"; fi
if [ $# -eq 1 ]; then
  root="$1"
else
  case "$0" in */*) root="${0%/*}/.." ;; *) root=.. ;; esac
fi
CDPATH='' cd -- "$root" 2>/dev/null || cannot_run "cannot enter $root, so nothing was checked"
[ -d scripts ] || cannot_run "no scripts/ folder in $root, so nothing was checked"

files=()
for f in scripts/*.sh .harness/*.example; do
  if [ -f "$f" ]; then files+=("$f"); fi
done

# grep prints <file>:<line>:<text>; /dev/null keeps the file name with one file.
while IFS= read -r hit; do
  f="${hit%%:*}" rest="${hit#*:}"; n="${rest%%:*}" text="${rest#*:}"
  if [[ "$text" =~ $COSTRULE_RE ]]; then
    viol "$f:$n: a comment restates the process rules of scripts/README.md — delete it, or keep only what is particular to this site"
  fi
  if [[ "$text" =~ $COMMENT_RE ]]; then continue; fi
  if [[ "$text" =~ $PROCESS_RE ]]; then
    viol "$f:$n: ${BASH_REMATCH[1]}${BASH_REMATCH[2]} starts a process — use \${p%/*} for dirname, \${p##*/} for basename (scripts/README.md)"
  fi
  masked="${text//"CDPATH='' cd"/CDPATH=_cd}"
  masked="${masked//"CDPATH='' pushd"/CDPATH=_pushd}"
  if [[ "$masked" =~ $ROOTCD_RE ]]; then
    viol "$f:$n: a bare cd into the folder of \$0 follows an exported CDPATH — write CDPATH='' cd -- \"\${0%/*}/..\" (scripts/README.md)"
  fi
done < <(grep -nE "$PROCESS_RE|$ROOTCD_RE|$COSTRULE_RE" "${files[@]}" /dev/null)

claimed=() all_re=""
while IFS= read -r f; do claimed+=("$f"); done < <(grep -lF -- "# $CLAIM" "${files[@]}" /dev/null)
for re in "${RES[@]}"; do all_re="${all_re:+$all_re|}($re)"; done

if [ "${#claimed[@]}" -gt 0 ]; then
  while IFS= read -r hit; do
    f="${hit%%:*}" rest="${hit#*:}"; n="${rest%%:*}" text="${rest#*:}"
    if [[ "$text" =~ $COMMENT_RE ]]; then continue; fi
    strip_code "$text"; code="$REPLY"
    i=0
    while [ "$i" -lt "${#RES[@]}" ]; do
      if [ -n "${STRIPS[$i]}" ]; then probe="$code"; else probe="$text"; fi
      if [[ "$probe" =~ ${RES[$i]} ]]; then
        viol "$f:$n: ${LABELS[$i]} needs bash 4 or later, but the file claims bash 3.2 — rewrite it in bash 3.2 syntax (scripts/README.md)"
        break
      fi
      i=$((i + 1))
    done
  done < <(grep -nE "$all_re" "${claimed[@]}" /dev/null)
fi

if [ "$found" -gt 0 ]; then
  printf 'script-conventions: FAIL — %s finding(s) above\n' "$found" >&2
  exit 1
fi
printf 'ok: script conventions: no %s, no bare cd into the folder of %s and no comment restating the process rules in %s files, no bash 4 syntax in the %s that claim bash 3.2\n' \
  "\$(dirname or \$(basename" "\$0" "${#files[@]}" "${#claimed[@]}"
