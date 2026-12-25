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
#                then `.harness/quick` if it exists. Both always run, and either
#                one failing fails the rung; the `FAIL:` lines of harness-check.sh
#                are then repeated after the hook's output. Without the hook, quick is
#                harness-check only and says so: a repo with code to lint or test
#                adds `.harness/quick` (see .harness/quick.example).
#                A `warn: evidence:` line of harness-check.sh is repeated last;
#                it does not change the exit code.
#   other rungs  run `.harness/<rung>` if present and executable; its exit code is
#                the result. If the hook is absent the rung is "not configured"
#                and FAILS (exit non-zero) — never a false green. A hook may opt
#                out by printing `skip: <reason>` as its only output AND exiting
#                0 (treated as pass, the reason shown); printing it and failing
#                is a failure. A bare `skip` still opts out but adds a `warn:`
#                line asking for the reason.
#   skipped      a hook that skips one check (a missing tool) prints a line that
#                starts with `skip:`, or `n/a:` for a check that cannot apply on
#                this machine, and goes on. The rung keeps its exit code, but a
#                passing rung then ends "passed with N skipped check(s)" and
#                names each one, so it never reads like a full run. Both
#                prefixes count: a suite that reports its own unrunnable cases
#                as `n/a:` is the same false green as a missing tool.
#
# Exit codes: 0 = the rung passed (or its hook opted out); 1 = it ran and found
# problems; 2 = it could not run: bad usage, no such rung, the rung's hook is
# absent ("not configured") or not executable, harness-check.sh could not run, or
# the hook itself exited 2, 126 or 127 (its own "could not run" and the shell's
# "cannot execute" / "command not found"). A hook keeps the same contract: exit 1
# for findings, 2 when it cannot start; a missing tool prints `skip:` and is not
# a failure (docs/HARNESS.md, Exit codes). When one part
# of `quick` found problems and another could not run, the rung exits 1: a known
# finding fails the change whatever else happened. Callers that test only for
# non-zero are unaffected.
#
# This is harness automation, not application code, and an unconfigured rung is
# honest (non-zero), so it does not violate the "no fake validation" rule in
# scripts/README.md.
#
# Shell conventions: scripts/README.md (bash 3.2).
set -uo pipefail

case "$0" in */*) CDPATH='' cd -- "${0%/*}/.." ;; *) cd .. ;; esac || exit 2

VALID_RUNGS="quick integration e2e platform release"

log()  { printf '%s\n' "$*"; }
err()  { printf 'Error: %s\n' "$*" >&2; }
fail() { err "$@"; exit 1; }
cannot_run() { err "$@"; exit 2; }
not_run_rc() { [ "$1" -eq 2 ] || [ "$1" -eq 126 ] || [ "$1" -eq 127 ]; }  # $1 = exit code

SKIPPED=""  # the `skip:` and `n/a:` lines the last hook printed, one per line
HOOK_ERROR=""  # why the last hook failed or could not be started

# Each process is slow on Git Bash: short text is cut with parameter expansion
# and read loops below, not tr, sed or grep.
passed() {  # $1 = rung; the final line, naming any skipped check
  local nl l
  if [ -z "$SKIPPED" ]; then
    log "=== validate:$1 passed ==="
    return 0
  fi
  nl="${SKIPPED//[!$'\n']/}"
  log "=== validate:$1 passed with $(( ${#nl} + 1 )) skipped check(s) ==="
  while IFS= read -r l; do printf 'skipped: %s\n' "$l"; done <<< "$SKIPPED"
}

run_hook() {  # $1 = rung; returns hook exit code, or 127 if the hook is absent;
              # any other non-zero code comes with HOOK_ERROR set
  local rung="$1" hook=".harness/$1" out rc
  [ -f "$hook" ] || return 127
  [ -x "$hook" ] || HOOK_ERROR="hook '$hook' exists but is not executable — run 'chmod +x $hook', then 'git update-index --chmod=+x $hook' once git tracks it and commit (on Windows git does not record chmod)"
  [ -z "$HOOK_ERROR" ] || return 126
  log "=== .harness/$rung ==="
  # Run once; capture so a single-line `skip: <reason>` (or bare `skip`) sentinel
  # can opt out. The opt-out is valid only on a clean exit: a hook that prints
  # `skip` and still fails is a failure, not a pass.
  out="$("$hook" 2>&1)"; rc=$?
  local text lead only first rest reason
  # The output without CRs. It holds exactly one non-blank line when, from its
  # first non-blank character, only blanks follow that line. Substrings, not
  # ${v#"$w"}, keep a long output cheap.
  text="$out"
  case "$text" in *$'\r'*) text="${text//$'\r'/}" ;; esac
  lead="${text%%[![:space:]]*}"
  only="${text:${#lead}}"
  first="${only%%$'\n'*}"
  rest="${only:${#first}}"
  if [ "$rc" -eq 0 ] && [ -n "$only" ] && [[ "$rest" != *[![:space:]]* ]]; then
    only="${first%"${first##*[![:space:]]}"}"
    case "$only" in
      skip|skip:*)
        reason="${only#skip}"; reason="${reason#:}"
        reason="${reason#"${reason%%[![:space:]]*}"}"
        if [ -n "$reason" ]; then
          log "skip: rung '$rung' opted out by its hook: $reason"
        else
          log "skip: rung '$rung' opted out by its hook, with no reason"
          log "warn: .harness/$rung opts out with a bare 'skip'; make it print 'skip: <reason>' so a later sweep can tell whether the reason still holds"
        fi
        return 0 ;;
    esac
  fi
  printf '%s\n' "$out"
  # One grep, and only when such a line may be there: a read loop takes a
  # byte per call from a pipe, too slow for a long output.
  SKIPPED=""
  case "$text" in
    *skip:*|*n/a:*) SKIPPED="$(exec grep -E '^(skip|n/a):' <<< "$text")" || SKIPPED="" ;;
  esac
  if [ "$rc" -ne 0 ]; then
    if not_run_rc "$rc"; then
      HOOK_ERROR="rung '$rung' could not run (hook exit $rc) — fix what its output names (an unset prerequisite, a setup error; a missing tool should print skip: instead), then rerun"
    else
      HOOK_ERROR="rung '$rung' failed (hook exit $rc)"
    fi
  fi
  return "$rc"
}

rung="${1:-}"
[ -n "$rung" ] || cannot_run "usage: validate.sh <${VALID_RUNGS// /|}>"
# A rung named as listed needs no grep; anything else is matched as before
# (grep reads the name as a pattern).
known=0
for r in $VALID_RUNGS; do [ "$r" != "$rung" ] || known=1; done
[ "$known" -eq 1 ] || grep -qx "$rung" < <(tr ' ' '\n' <<< "$VALID_RUNGS") \
  || cannot_run "unknown rung '$rung' (expected one of: $VALID_RUNGS)"

if [ "$rung" = "quick" ]; then
  log "=== harness-check (base) ==="
  base="$(exec bash scripts/harness-check.sh 2>&1)"; base_rc=$?
  printf '%s\n' "$base"
  hook_rc=0; hook_note=""
  if [ -f ".harness/quick" ]; then
    run_hook quick; hook_rc=$?
    hook_note="; .harness/quick exited 0"
  else
    log "note: no .harness/quick hook — quick = harness-check only. Add .harness/quick (see .harness/quick.example) once the repo has code to lint or test."
  fi
  log ""
  if [ "$base_rc" -ne 0 ] || [ "$hook_rc" -ne 0 ]; then
    if [ "$hook_rc" -ne 0 ]; then
      err "$HOOK_ERROR"
      hook_note=""
    fi
    if [ "$base_rc" -ne 0 ]; then
      # The hook's output may have pushed these out of sight.
      grep '^FAIL: ' <<< "$base" >&2
      if not_run_rc "$base_rc"; then
        err "harness-check could not run (exit $base_rc)$hook_note"
      else
        err "harness-check failed$hook_note"
      fi
    fi
    # 1 when either part found problems; 2 only when nothing failed but something could not run.
    if { [ "$base_rc" -ne 0 ] && ! not_run_rc "$base_rc"; } \
      || { [ "$hook_rc" -ne 0 ] && ! not_run_rc "$hook_rc"; }; then
      exit 1
    fi
    exit 2
  fi
  passed quick
  # Repeated here, where output cut to its last lines still shows them; grep
  # runs only when there may be one.
  case "$base" in *'warn: evidence: '*) grep '^warn: evidence: ' <<< "$base" ;; esac
  exit 0
fi

# Non-quick rungs are pure project hooks.
if run_hook "$rung"; then
  log ""
  passed "$rung"
  exit 0
else
  rc=$?
  if [ "$rc" -eq 127 ] && [ -z "$HOOK_ERROR" ]; then
    cannot_run "rung '$rung' is not configured — add an executable .harness/$rung hook (see .harness/$rung.example), or it cannot be claimed as passing."
  fi
  not_run_rc "$rc" && cannot_run "$HOOK_ERROR"
  fail "$HOOK_ERROR"
fi
