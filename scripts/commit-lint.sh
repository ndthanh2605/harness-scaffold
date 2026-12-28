#!/usr/bin/env bash
#
# commit-lint.sh — check a commit message before `git commit -F <file>`.
#
# Usage: commit-lint.sh --message-file <file>
#
# Rules: the subject (line 1) is `type(scope): summary` with type one of
# feat|fix|docs|refactor|test|chore, the scope optional, and an optional `!`
# (breaking change) before the colon; the subject is 72 characters or fewer; a
# later line starts with `Why: `. On a story branch (story/<ID>-<slug> or
# story/<epic>-<ID>-<slug>, read from the current folder's repository), the
# scope names that story: `type(<ID>): ...` on a branch with no epic,
# `type(<epic>-<ID>): ...` on an epic branch (a bare ID there can match a
# packet in another epic), alone or in a comma list, in any letter case;
# records-only commits too.
# Off a story branch (another branch, detached HEAD, no repository, no git)
# this rule does not apply. A closing `🤖` line or an attribution trailer is
# allowed, never required. Trailing CRs are ignored.
#
# Exit 0 = passes. 1 = one or more rules fail (each printed with its fix).
# 2 = usage error, missing file, or empty message.
#
# Lint at commit time only: a push range may hold other sessions' commits.
#
# Shell conventions: scripts/README.md (bash 3.2).
set -euo pipefail

MAX_SUBJECT=72
TYPE_RE='^(feat|fix|docs|refactor|test|chore)(\([^)]+\))?!?: [^ ]'

usage_fail() { printf 'Error: %s\n' "$*" >&2; exit 2; }

[ "$#" -eq 2 ] && [ "$1" = "--message-file" ] || usage_fail "usage: commit-lint.sh --message-file <file>"
file="$2"
[ -f "$file" ] || usage_fail "message file '$file' not found — write the message to a file first"

msg="$(tr -d '\r' < "$file")"
[ -n "$(printf '%s' "$msg" | tr -d '[:space:]')" ] || usage_fail "message file '$file' is empty — write the subject, a blank line, and a 'Why:' line"

subject="${msg%%$'\n'*}"
failures=0
lint_fail() { printf 'FAIL: %s\n' "$*" >&2; failures=$((failures + 1)); }

if ! grep -qE "$TYPE_RE" <<< "$subject"; then
  lint_fail "subject '$subject' is not 'type(scope): summary' — start it with one of feat, fix, docs, refactor, test, chore, then an optional (scope), an optional '!', ': ', and the summary"
fi

# Count characters, not bytes: drop UTF-8 continuation bytes (0x80-0xBF), so the
# count does not depend on the locale.
chars="$(printf '%s' "$subject" | LC_ALL=C tr -d '\200-\277' | wc -c | tr -d '[:space:]')"
if [ "$chars" -gt "$MAX_SUBJECT" ]; then
  lint_fail "subject is $chars characters, over $MAX_SUBJECT — shorten the summary and move detail into the body"
fi

if ! grep -qE '^Why: [^ ]' < <(tail -n +2 <<< "$msg"); then
  lint_fail "no 'Why:' line — add a body line 'Why: <the reason for this change>' after the subject"
fi

# The story of a story branch. A branch name is not a listed path, so it is
# parsed here with the epic and story-ID shapes of scripts/list-packets.sh
# (lp_epic_shape, lp_id_shape), letter for letter. An ID starts with a letter,
# so story/E07-US-007-x is epic E07 and US-007, while story/E12-34-x is E12-34.
# The ID ends where its shape ends (story/US-007x-y is US-007), as
# .harness/deviation-scan reads the branch.
branch="$(git symbolic-ref --short -q HEAD 2>/dev/null)" || branch=""
branch_re='^story/(E[0-9]+-)?([A-Za-z][A-Za-z0-9_]*-[0-9]+)'
if [[ "$branch" =~ $branch_re ]]; then
  story="${BASH_REMATCH[1]}${BASH_REMATCH[2]}" named=0
  scope_re='^[a-z]+\(([^)]+)\)'
  if [[ "$subject" =~ $scope_re ]]; then
    shopt -s nocasematch
    IFS=, read -r -a tokens <<< "${BASH_REMATCH[1]}"
    for t in ${tokens[@]+"${tokens[@]}"}; do
      t="${t#"${t%%[![:space:]]*}"}"; t="${t%"${t##*[![:space:]]}"}"
      if [[ "$t" == "$story" ]]; then named=1; fi
    done
    shopt -u nocasematch
  fi
  if [ "$named" -eq 0 ]; then
    lint_fail "subject scope does not name story $story of branch '$branch' — write the subject as 'type($story): summary'; a scope may list several stories, comma-separated, one of them $story"
  fi
fi

if [ "$failures" -gt 0 ]; then
  printf 'commit-lint: %d rule(s) failed in %s.\n' "$failures" "$file" >&2
  exit 1
fi
printf 'ok: commit-lint: message passes.\n'
