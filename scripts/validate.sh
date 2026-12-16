#!/usr/bin/env bash
#
# validate.sh — language-agnostic validation runner for the harness.
#
# Ships the validation MECHANISM, never the policy. Each rung maps to a
# project-owned hook at `.harness/<rung>`; the scaffold ships `.harness/*.example`
# templates. An installed project copies an example to the real name and fills in
# its own commands, in any language — no edits to this script.
#
# Usage: validate.sh <rung>
#   rungs: quick | integration | e2e | platform | release
#
# Rung semantics:
#   quick        always runs scripts/harness-check.sh (the zero-product base),
#                then `.harness/quick` if it exists. Without the hook, quick is
#                harness-check only and says so: a repo with code to lint or test
#                adds `.harness/quick` (see .harness/quick.example).
#                A `warn: evidence:` line of harness-check.sh is repeated last;
#                it does not change the exit code.
#   other rungs  run `.harness/<rung>` if present and executable; its exit code is
#                the result. If the hook is absent the rung is "not configured"
#                and FAILS (exit non-zero) — never a false green. A hook may opt
#                out by printing `skip` as its only output AND exiting 0
#                (treated as pass); printing `skip` and failing is a failure.
#   skipped      a hook that skips one check (a missing tool) prints a line that
#                starts with `skip:` and goes on. The rung keeps its exit code,
#                but a passing rung then ends "passed with N skipped check(s)"
#                and names each one, so it never reads like a full run.
#
# This is harness automation, not application code, and an unconfigured rung is
# honest (non-zero), so it does not violate the "no fake validation" rule in
# scripts/README.md.
#
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1

VALID_RUNGS="quick integration e2e platform release"

log()  { printf '%s\n' "$*"; }
fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }

SKIPPED=""  # the `skip:` lines the last hook printed, one per line

passed() {  # $1 = rung; the final line, naming any skipped check
  local n
  if [ -z "$SKIPPED" ]; then
    log "=== validate:$1 passed ==="
    return 0
  fi
  n="$(printf '%s\n' "$SKIPPED" | grep -c '')"
  log "=== validate:$1 passed with $n skipped check(s) ==="
  printf '%s\n' "$SKIPPED" | sed 's/^/skipped: /'
}

run_hook() {  # $1 = rung; returns hook exit code, or 127 if the hook is absent
  local rung="$1" hook=".harness/$1" out rc
  [ -f "$hook" ] || return 127
  [ -x "$hook" ] || fail "hook '$hook' exists but is not executable — run 'chmod +x $hook', then 'git update-index --chmod=+x $hook' once git tracks it and commit (on Windows git does not record chmod)"
  log "=== .harness/$rung ==="
  # Run once; capture so a single-line `skip` sentinel can opt out. The opt-out
  # is valid only on a clean exit: a hook that prints `skip` and still fails is
  # a failure, not a pass.
  out="$("$hook" 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ] && [ "$(printf '%s' "$out" | tr -d '[:space:]')" = "skip" ]; then
    log "skip: rung '$rung' opted out by its hook"
    return 0
  fi
  printf '%s\n' "$out"
  SKIPPED="$(printf '%s\n' "$out" | tr -d '\r' | grep '^skip:' || true)"
  return "$rc"
}

rung="${1:-}"
[ -n "$rung" ] || fail "usage: validate.sh <$(printf '%s' "$VALID_RUNGS" | tr ' ' '|')>"
grep -qx "$rung" < <(tr ' ' '\n' <<< "$VALID_RUNGS") \
  || fail "unknown rung '$rung' (expected one of: $VALID_RUNGS)"

if [ "$rung" = "quick" ]; then
  log "=== harness-check (base) ==="
  base="$(bash scripts/harness-check.sh)"; rc=$?
  printf '%s\n' "$base"
  [ "$rc" -eq 0 ] || fail "harness-check failed"
  if [ -f ".harness/quick" ]; then
    run_hook quick || fail "rung 'quick' failed"
  else
    log "note: no .harness/quick hook — quick = harness-check only. Add .harness/quick (see .harness/quick.example) once the repo has code to lint or test."
  fi
  log ""
  passed quick
  # Repeated here, where output cut to its last lines still shows them.
  grep '^warn: evidence: ' <<< "$base"
  exit 0
fi

# Non-quick rungs are pure project hooks.
if run_hook "$rung"; then
  log ""
  passed "$rung"
  exit 0
else
  rc=$?
  if [ "$rc" -eq 127 ]; then
    fail "rung '$rung' is not configured — add an executable .harness/$rung hook (see .harness/$rung.example), or it cannot be claimed as passing."
  fi
  fail "rung '$rung' failed (hook exit $rc)"
fi
