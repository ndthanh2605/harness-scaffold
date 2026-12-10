#!/usr/bin/env bash
#
# secret-scan.sh — refuse secret-looking files before they are committed or pushed.
#
# Usage: secret-scan.sh --staged       scan paths the index adds or changes (before a commit)
#        secret-scan.sh <a>..<b>       scan paths every commit in a range adds or changes
#                                      (before a push)
#
# Exit 0 = no path matches. 1 = one or more paths match (each printed with its
# fix). 2 = usage error or nothing to scan: nothing staged, an argument without
# '..', an unresolvable range, or a range that lists no commits. A range with no
# commits checks nothing, so it fails closed instead of passing.
#
# Range mode reads each commit (merges against every parent, root commits
# included), so a file added in one commit and deleted in a later one is still
# caught: it is in the pushed history. Deletions alone are never a hit, so
# removing a secret file passes, and a range or index whose only changes are
# deletions passes with 0 paths checked. Paths are read NUL-separated, so
# quoting never hides a name. The git settings that would narrow the listing
# are pinned (log.diffMerges, diff.relative; --root overrides log.showRoot), so
# a user's own git config cannot turn the scan off.
#
# This file holds the only copy of the pattern. It checks paths, not contents,
# and matches the lowercased path, so case variants (.ENV, X.PEM) are hits.
#
set -euo pipefail
# Case folding below is ASCII-only and the same on every machine.
export LC_ALL=C

SECRET_PATH_RE='(\.env([./]|$)|(^|/)\.env[^/]*$|id_rsa|\.(key|pem|p12|crt|secret)$|(^|/)secrets/)'

usage_fail() { printf 'Error: %s\n' "$*" >&2; exit 2; }
git_pinned() { git -c log.diffMerges=separate -c diff.relative=false "$@"; }

[ "$#" -eq 1 ] || usage_fail "usage: secret-scan.sh --staged | <base>..<head>"
arg="$1"
list="$(mktemp)"
trap 'rm -f "$list"' EXIT

if [ "$arg" = "--staged" ]; then
  mode="staged"
  if git_pinned diff --cached --quiet; then
    usage_fail "nothing is staged — stage the files to commit with 'git add <file>', then rerun"
  fi
  git_pinned diff --cached --name-only -z --diff-filter=d > "$list" \
    || usage_fail "could not read the index — run this inside a git work tree"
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
  git_pinned log --root -m --name-only -z --format= --diff-filter=d "$arg" > "$list" \
    || usage_fail "could not list the files changed in range '$arg'"
fi

count=0 hits=0
declare -A seen=()
while IFS= read -r -d '' p; do
  if [ -z "$p" ] || [ -n "${seen[$p]+x}" ]; then continue; fi
  seen[$p]=1
  count=$((count + 1))
  if [[ "${p,,}" =~ $SECRET_PATH_RE ]]; then
    hits=$((hits + 1))
    if [ "$mode" = "staged" ]; then
      printf "FAIL: %s matches a secret-file pattern — unstage it (git restore --staged '%s'), add it to .gitignore, then rerun\n" "$p" "$p" >&2
    else
      printf "FAIL: %s matches a secret-file pattern in %s — remove it from those commits (rewrite them without it, add it to .gitignore), then rerun\n" "$p" "$arg" >&2
    fi
  fi
done < "$list"

if [ "$hits" -gt 0 ]; then
  exit 1
fi
printf 'ok: secret-scan: %s path(s) checked, no secret-file match.\n' "$count"
