#!/usr/bin/env bash
#
# secret-scan.sh — refuse secret-looking files before they are committed or pushed.
#
# Usage: secret-scan.sh --staged       scan paths in the index (before a commit)
#        secret-scan.sh <a>..<b>       scan paths changed in a range (before a push)
#
# Exit 0 = no path matches. 1 = one or more paths match (each printed with its
# fix). 2 = usage error or nothing to scan: nothing staged, an argument without
# '..', an unresolvable range, or a range that lists no commits. A scan over an
# empty range checks nothing, so it fails closed instead of passing.
#
# This file holds the only copy of the pattern. It checks paths, not contents.
#
set -euo pipefail

SECRET_PATH_RE='(\.env([./]|$)|(^|/)\.env[^/]*$|id_rsa|\.(key|pem|p12|crt|secret)$|(^|/)secrets/)'

usage_fail() { printf 'Error: %s\n' "$*" >&2; exit 2; }

[ "$#" -eq 1 ] || usage_fail "usage: secret-scan.sh --staged | <base>..<head>"
arg="$1"

if [ "$arg" = "--staged" ]; then
  mode="staged"
  paths="$(git -c core.quotepath=false diff --cached --name-only)" \
    || usage_fail "could not read the index — run this inside a git work tree"
  [ -n "$paths" ] || usage_fail "nothing is staged — stage the files to commit with 'git add <file>', then rerun"
else
  mode="range"
  case "$arg" in
    *..*) ;;
    *) usage_fail "'$arg' is not a range — pass <base>..<head> (for example origin/main..HEAD) or --staged" ;;
  esac
  commits="$(git rev-list "$arg" 2>/dev/null)" \
    || usage_fail "range '$arg' does not resolve — check both ends exist (git fetch origin; git remote set-head origin -a)"
  [ -n "$commits" ] \
    || usage_fail "range '$arg' lists no commits, so a scan would check nothing — an empty base usually means no upstream and no origin/HEAD: run 'git remote set-head origin -a' and recompute the range"
  paths="$(git -c core.quotepath=false diff --name-only "$arg")" \
    || usage_fail "could not diff range '$arg'"
fi

count="$(printf '%s\n' "$paths" | grep -c '')"

# grep exits 1 when nothing matches, which is the passing case.
if hits="$(printf '%s\n' "$paths" | grep -E "$SECRET_PATH_RE")"; then
  while IFS= read -r p; do
    if [ "$mode" = "staged" ]; then
      printf "FAIL: %s matches a secret-file pattern — unstage it (git restore --staged '%s'), add it to .gitignore, then rerun\n" "$p" "$p" >&2
    else
      printf "FAIL: %s matches a secret-file pattern in %s — remove it from those commits (git rm --cached '%s', add it to .gitignore, recommit), then rerun\n" "$p" "$arg" "$p" >&2
    fi
  done <<< "$hits"
  exit 1
fi

printf 'ok: secret-scan: %s path(s) checked, no secret-file match.\n' "$count"
