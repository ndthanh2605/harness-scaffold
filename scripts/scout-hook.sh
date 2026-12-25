#!/usr/bin/env bash
#
# scout-hook.sh — the command a PostToolUse hook runs for scout-enrich.py.
#
# Reads the hook payload on stdin and prints the JSON of scout-enrich.py, or
# nothing. It runs after every Grep and Bash call of everyone who works in the
# repository, so it never fails and never prints an error: without Python, the
# language pack or its grammars it does nothing. To see what is missing, run
# `python scripts/scout-enrich.py --status`.
#
# Shell conventions: scripts/README.md (bash 3.2).
[ "${SCOUT_ENRICH:-}" != "off" ] || exit 0

payload="$(cat)"
# Most Bash calls are not searches. The payload also holds the output, so this
# lets some of them through, which scout-enrich.py then ignores. In JSON a
# newline or tab before the name is the two characters \n or \t.
search='(^|[^[:alnum:]_]|\\[nt])(rg|[ef]?grep)[^[:alnum:]_]'
[[ "$payload" == *'"Grep"'* || "$payload" =~ $search ]] || exit 0

# Without a Python, `py` on Windows would download and install one.
export PYTHON_MANAGER_AUTOMATIC_INSTALL=false

script="${BASH_SOURCE[0]%/*}/scout-enrich.py"
# A name on PATH may be a Windows Store alias that starts nothing, or a Python
# that is too old: the first one that answers with JSON is used. On Windows `py`
# is the likeliest, and each alias costs about 0.2 s.
names="python3 python py"
case "${OSTYPE:-}" in msys*|cygwin*) names="py python3 python" ;; esac
# One process per name: a here-string, not a pipe (the newline it adds is JSON
# white space). Its redirect comes after 2>/dev/null, so a temp file that cannot
# be made prints nothing either.
for python in $names; do
  out="$(exec "$python" "$script" 2>/dev/null <<< "$payload")" || continue
  case "$out" in
    '{}'*) exit 0 ;;
    '{'*)  printf '%s\n' "$out"; exit 0 ;;
  esac
done
exit 0
