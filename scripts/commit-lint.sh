#!/usr/bin/env bash
#
# commit-lint.sh — check a commit message before `git commit -F <file>`.
#
# Usage: commit-lint.sh --message-file <file>
#
# Rules: the subject (line 1) is `type(scope): summary` with type one of
# feat|fix|docs|refactor|test|chore; the subject is 72 characters or fewer; a
# later line starts with `Why: `. A closing `🤖` line or an attribution trailer
# is allowed, never required. Trailing CRs are ignored.
#
# Exit 0 = passes. 1 = one or more rules fail (each printed with its fix).
# 2 = usage error, missing file, or empty message.
#
# Lint at commit time only: a push range may hold other sessions' commits.
#
set -euo pipefail

MAX_SUBJECT=72
TYPE_RE='^(feat|fix|docs|refactor|test|chore)(\([^)]+\))?: [^ ]'

usage_fail() { printf 'Error: %s\n' "$*" >&2; exit 2; }

[ "$#" -eq 2 ] && [ "$1" = "--message-file" ] || usage_fail "usage: commit-lint.sh --message-file <file>"
file="$2"
[ -f "$file" ] || usage_fail "message file '$file' not found — write the message to a file first"

msg="$(tr -d '\r' < "$file")"
[ -n "$(printf '%s' "$msg" | tr -d '[:space:]')" ] || usage_fail "message file '$file' is empty — write the subject, a blank line, and a 'Why:' line"

subject="$(printf '%s\n' "$msg" | head -n 1)"
failures=0
lint_fail() { printf 'FAIL: %s\n' "$*" >&2; failures=$((failures + 1)); }

if ! printf '%s\n' "$subject" | grep -qE "$TYPE_RE"; then
  lint_fail "subject '$subject' is not 'type(scope): summary' — start it with one of feat, fix, docs, refactor, test, chore, then an optional (scope), ': ', and the summary"
fi

# Count characters, not bytes: drop UTF-8 continuation bytes (0x80-0xBF), so the
# count does not depend on the locale. Count from $msg directly: a $(...) around
# the subject would drop a trailing CR on MSYS bash only.
chars="$(printf '%s\n' "$msg" | head -n 1 | LC_ALL=C tr -d '\200-\277\n' | wc -c | tr -d '[:space:]')"
if [ "$chars" -gt "$MAX_SUBJECT" ]; then
  lint_fail "subject is $chars characters, over $MAX_SUBJECT — shorten the summary and move detail into the body"
fi

if ! printf '%s\n' "$msg" | tail -n +2 | grep -qE '^Why: [^ ]'; then
  lint_fail "no 'Why:' line — add a body line 'Why: <the reason for this change>' after the subject"
fi

if [ "$failures" -gt 0 ]; then
  printf 'commit-lint: %d rule(s) failed in %s.\n' "$failures" "$file" >&2
  exit 1
fi
printf 'ok: commit-lint: message passes.\n'
