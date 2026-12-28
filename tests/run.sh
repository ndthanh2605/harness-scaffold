#!/usr/bin/env bash
#
# tests/run.sh — regression suite for this repository's own gate scripts.
#
# One case per past gate defect, a golden install test, and the contracts of
# scripts/secret-scan.sh and scripts/commit-lint.sh (US-013). Repo-local: run by
# .harness/quick, never installed downstream.
#
# Usage: bash tests/run.sh                    run every case
#        TESTS_ONLY="case1 case2" bash tests/run.sh   run the named cases
#        TESTS_JOBS=<n> bash tests/run.sh     cases run in parallel (default 8)
#        TESTS_TRACE=1 TESTS_ONLY=... bash tests/run.sh   trace those cases too
#        TESTS_TIMES=<n> bash tests/run.sh    also print where the time went: setup,
#                                             cases, message trace, the n slowest cases
#
# Each case works in its own temp copy of the working tree (uncommitted changes
# included) and never writes to the repository. Prints one `ok:` or `FAIL:` line
# per case. A full run (no TESTS_ONLY) also traces the gate scripts and prints a
# `FAIL: message trace:` line per message no case printed (see GATE_MESSAGES).
# Exit 1 if any case or the trace check fails, 0 otherwise.
#
set -euo pipefail
# wait -n -p (the driver) needs bash 5.1.
if [ "${BASH_VERSINFO[0]}" -lt 5 ] || { [ "${BASH_VERSINFO[0]}" -eq 5 ] && [ "${BASH_VERSINFO[1]}" -lt 1 ]; }; then
  printf 'Error: tests/run.sh needs bash 5.1 or later; this is bash %s\n' "$BASH_VERSION" >&2; exit 2
fi
trap 'printf "tests/run.sh: error on line %s: %s\n" "$LINENO" "$BASH_COMMAND" >&2' ERR

case "$0" in */*) ROOT="${0%/*}/.." ;; *) ROOT=".." ;; esac
# The absolute path with builtins, not a $(cd && pwd) fork (US-092).
CDPATH='' cd -- "$ROOT"; ROOT="$PWD"; cd -- "$OLDPWD"
T_START="$EPOCHREALTIME"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# No git auto maintenance or auto gc in the run (US-090): after each commit,
# fetch and push git would start it, two processes that do nothing for a test
# repo, and each process is slow on Git Bash. Set as command-line config in the
# environment, appended to any the caller set; no case tests maintenance or gc.
GIT_CONFIG_COUNT="${GIT_CONFIG_COUNT:-0}"
case "$GIT_CONFIG_COUNT" in *[!0-9]*) GIT_CONFIG_COUNT=0 ;; esac
export "GIT_CONFIG_KEY_$GIT_CONFIG_COUNT=maintenance.auto" "GIT_CONFIG_VALUE_$GIT_CONFIG_COUNT=false"
export "GIT_CONFIG_KEY_$((GIT_CONFIG_COUNT + 1))=gc.auto" "GIT_CONFIG_VALUE_$((GIT_CONFIG_COUNT + 1))=0"
export GIT_CONFIG_COUNT=$((GIT_CONFIG_COUNT + 2))
# A push to a local origin still started `git maintenance run --auto` in the
# origin: git drops the GIT_CONFIG_* variables for its local transport, so
# receive-pack never saw them (US-092). The same settings, plus receive.autogc,
# in a global config file that first includes the caller's own global files, as
# git would have read them (`~` follows HOME, also where a case changes it).
# shellcheck disable=SC2088  # the ~ is for git, which expands it when it reads
if [ -n "${GIT_CONFIG_GLOBAL:-}" ]; then
  GIT_INCLUDES="$GIT_CONFIG_GLOBAL"
elif [ -n "${XDG_CONFIG_HOME:-}" ]; then
  GIT_INCLUDES="$XDG_CONFIG_HOME/git/config"$'\n'"~/.gitconfig"
else
  GIT_INCLUDES="~/.config/git/config"$'\n'"~/.gitconfig"
fi
{
  printf '[include]\n'
  while IFS= read -r f; do printf '\tpath = %s\n' "$f"; done <<< "$GIT_INCLUDES"
  printf '[maintenance]\n\tauto = false\n[gc]\n\tauto = 0\n[receive]\n\tautogc = false\n'
} > "$WORK/gitconfig"
export GIT_CONFIG_GLOBAL="$WORK/gitconfig"

# --- Base fixture: a copy of the working tree --------------------------------
# Tracked and untracked-but-not-ignored files that exist on disk. This repo's
# own story packets are removed: they are not under test, and harness-check
# runs slowly on Git Bash in proportion to the number of packets.
# The packets are left out of the copy, not copied and then deleted: hundreds
# of small files written for nothing are slow on Windows (US-092).
BASE="$WORK/base"
mkdir -p "$BASE"
git -C "$ROOT" ls-files -co --exclude-standard -z | while IFS= read -r -d '' f; do
  case "$f" in docs/stories/US-*|docs/handoff/*) continue ;; esac
  if [ -f "$ROOT/$f" ]; then printf '%s\0' "$f"; fi
done | tar -C "$ROOT" --null -T - -cf - | tar -xf - -C "$BASE"

# Built once and copied per case (US-054): one cp costs one process, where
# mktemp, git init and git config cost three, and each is slow on Git Bash.
# The base fixture itself is the fixture template once it holds the empty
# repo's .git: no case writes to $BASE, and one copy of the tree is saved
# (US-092). tpl_base builds both when a run starts more than one case (see the
# driver); a run of one case builds them only if that case needs a fixture, as
# the nested runs of trace_check_fails do not.
TPL_REPO="$WORK/tpl-repo" TPL_FIXTURE="$BASE"
tpl_base() {
  [ ! -d "$TPL_REPO" ] || return 0
  git init -q "$TPL_REPO"
  # As `git config core.autocrlf false` did, without its process.
  printf '[core]\n\tautocrlf = false\n' >> "$TPL_REPO/.git/config"
  cp -R "$TPL_REPO/.git" "$BASE/"
}

# --- Helpers -------------------------------------------------------------------
# copy_template <template> <stem> [<var>]: a copy of the template at a new path
# $WORK/<stem>.<n>; sets variable <var> to the path, or prints it when there is
# no <var>. Every case runs in its own process, so BASHPID tells apart the
# copies being made at once. Setting <var> costs no $( ) fork (US-090).
copy_template() {
  local _ct_d="$WORK/$2.$BASHPID"
  while [ -e "$_ct_d" ]; do _ct_d="$WORK/$2.$BASHPID.$RANDOM"; done
  cp -R "$1" "$_ct_d"
  if [ -n "${3:-}" ]; then printf -v "$3" '%s' "$_ct_d"; else printf '%s\n' "$_ct_d"; fi
}

# new_fixture [<var>]: a fresh git repo holding a copy of the base fixture.
new_fixture() { tpl_base; copy_template "$TPL_FIXTURE" fx "${1:-}"; }

# new_repo [<var>]: an empty git repo.
new_repo() { tpl_base; copy_template "$TPL_REPO" repo "${1:-}"; }

# --- Templates of the costliest fixtures (US-085) ------------------------------
# mk_wt_repo, mk_started_repo, mk_update_repos and mk_installed_repo each cost
# tens of processes; mk_scan_repo and mk_evidence_repo, called often, several
# (US-092). When a run selects more than one case, start_templates
# (see the driver) builds each of them once, in the background, with the same
# function a case calls, while the first cases run. A case that needs one waits
# for its build to end (a read on a pipe that closes then, so no process),
# copies it, and rewrites the copied paths in the git files that hold them. Where
# there is no template (a run of one case, or a build that failed), the case
# builds its own fixture, as before: a template changes what a fixture costs,
# never what it holds.

# tpl_src <name>: waits for template <name>'s build to end; sets TPL_SRC to the
# lines of $WORK/tpl-<name>.path (the built paths). Fails when there is none.
tpl_src() {
  local fd="TPL_FD_$1"
  [ -n "${!fd:-}" ] || return 1
  read -r -u "${!fd}" _ || true
  [ -s "$WORK/tpl-$1.path" ] || return 1
  IFS= read -r -d '' TPL_SRC < "$WORK/tpl-$1.path" || true
}

# new_path <stem>: sets REPLY to a path $WORK/<stem>.<n> that does not exist.
new_path() {
  REPLY="$WORK/$1.$BASHPID"
  while [ -e "$REPLY" ] || [ -e "$REPLY.origin" ] || [ -e "$REPLY.wt" ]; do REPLY="$WORK/$1.$BASHPID.$RANDOM"; done
}

# rebase_paths <old> <new> <file...>: replaces each "/<old>" with "/<new>" in
# the files (<old> and <new> are folder names under $WORK), with builtins
# only. Git writes the path in POSIX or in Windows form; the name is in both.
rebase_paths() {
  local old="/$1" new="/$2" f s; shift 2
  for f in "$@"; do
    [ -f "$f" ] || continue
    IFS= read -r -d '' s < "$f" || true
    printf '%s' "${s//"$old"/"$new"}" > "$f"
  done
}

# tpl_copy_repo <name>: copies template <name>, a repo from mk_wt_repo or
# mk_started_repo with its <path>.origin and any <path>.wt; prints the copy's
# path. Fails when there is no template.
tpl_copy_repo() {
  local src d x
  tpl_src "$1" || return 1
  src="${TPL_SRC%$'\n'}"
  new_path wt; d="$REPLY"
  for x in "" .origin .wt; do
    if [ -e "$src$x" ]; then cp -R "$src$x" "$d$x"; fi
  done
  rebase_paths "${src##*/}" "${d##*/}" "$d/.git/config" "$d"/.git/worktrees/*/gitdir "$d.wt"/*/.git
  printf '%s\n' "$d"
}

gcommit() {  # $1 = repo, $2 = message, rest = git commit options; commits whatever is staged
  git -C "$1" -c user.name=tests -c user.email=tests@example.invalid commit -q -m "$2" "${@:3}"
}

to_crlf() {  # $1 = file, rewritten with CRLF line endings
  local l
  while IFS= read -r l || [ -n "$l" ]; do printf '%s\r\n' "$l"; done < "$1" > "$1.crlf"
  mv "$1.crlf" "$1"
}

# Shell builtins, for run and run_stdin (through a file: no fork, US-092).
declare -A BUILTINS=()
compgen -b > "$WORK/builtins"
while IFS= read -r b; do BUILTINS[$b]=1; done < "$WORK/builtins"
# is_program <name>: whether <name> runs a program, not a function or builtin.
is_program() { [ -n "$1" ] && ! declare -F "$1" >/dev/null && [ -z "${BUILTINS[$1]:-}" ]; }

# run <cmd...>: sets OUT (stdout+stderr) and RC. A program (not a function or
# a builtin) is exec'd in the $( ): bash keeps a fork for it otherwise, as the
# command has a redirect (US-090).
run() {
  if is_program "${1:-}"; then
    if OUT="$(exec "$@" 2>&1)"; then RC=0; else RC=$?; fi
  elif OUT="$("$@" 2>&1)"; then RC=0; else RC=$?; fi
}

# stdin_to <file>: writes this function's stdin to <file>, as `cat > <file>`
# did, with no process (text only: a NUL byte ends it).
stdin_to() {
  local _st_s=""
  IFS= read -r -d '' _st_s || true
  printf '%s' "$_st_s" > "$1"
}

# strip_cr <var>: removes every CR from variable <var>, then its trailing
# newlines, as $(tr -d '\r') did, without the two processes.
strip_cr() {
  local -n _sc_v="$1"
  _sc_v="${_sc_v//$'\r'/}"
  _sc_v="${_sc_v%"${_sc_v##*[!$'\n']}"}"
}

# run_stdin <payload> <cmd...>: runs cmd with the bytes of <payload> as its
# whole stdin; sets OUT (stdout) and ERR (stderr), both without CR, and RC, the
# command's own exit status. Use it, never `<writer> | <cmd>`, to feed the
# program under test: a command that exits without reading stdin sends the
# writer SIGPIPE, and under pipefail the writer's 141 replaces the command's
# status, flakily, as it depends on load. A file has no writer; the per-process
# names need no mktemp process. The quick hook greps for a pipe that bypasses it.
run_stdin() {
  local in="$WORK/stdin.$BASHPID" e="$WORK/stderr.$BASHPID"
  printf '%s' "$1" > "$in"; shift
  if is_program "${1:-}"; then
    if OUT="$(exec "$@" < "$in" 2>"$e")"; then RC=0; else RC=$?; fi
  elif OUT="$("$@" < "$in" 2>"$e")"; then RC=0; else RC=$?; fi
  ERR=""; IFS= read -r -d '' ERR < "$e" || true
  strip_cr OUT; strip_cr ERR
}

# Expectation failures end the case with a message for the summary line.
case_fail() { printf '%s\n' "$*" > "$CASE_MSG"; exit 1; }
# Ends a case that cannot run on this platform; the summary names it.
not_applicable() { printf '%s\n' "$*" > "${CASE_MSG%.msg}.na"; exit 0; }
expect_rc() {  # $1 = expected exit code, $2 = what was run
  [ "$RC" -eq "$1" ] || case_fail "$2: expected exit $1, got $RC; output: $(printf '%s' "$OUT" | tail -n 3 | tr '\n' ' ')"
}
# has_out: whether OUT holds fixed string $1, a pattern list per line like
# grep -F; a bash match when $1 is one line, as a grep costs a process.
has_out() {
  case "$1" in
    *$'\n'*) grep -qF -- "$1" <<< "$OUT" ;;
    *) [[ "$OUT" == *"$1"* ]] ;;
  esac
}
expect_out() {  # $1 = fixed string expected in OUT, $2 = what was run
  has_out "$1" || case_fail "$2: expected output containing '$1', got: $(printf '%s' "$OUT" | tail -n 3 | tr '\n' ' ')"
}
expect_no_out() {  # $1 = fixed string that must not be in OUT, $2 = what was run
  if has_out "$1"; then
    case_fail "$2: expected no '$1' in output, got: $(printf '%s' "$OUT" | grep -F -- "$1" | head -n 1)"
  fi
}

# --- AC2: one case per fixed gate defect ---------------------------------------

# d2f9157: `skip` + non-zero exit was reported as a pass.
case_validate_skip_nonzero() {
  local d; new_fixture d
  printf '#!/bin/sh\necho skip\nexit 3\n' > "$d/.harness/integration"
  chmod +x "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 1 "validate.sh integration (hook prints skip, exits 3)"
  expect_out "hook exit 3" "validate.sh integration (hook prints skip, exits 3)"
  printf '#!/bin/sh\necho skip\nexit 0\n' > "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 0 "validate.sh integration (hook prints skip, exits 0)"
  expect_out "opted out" "validate.sh integration (hook prints skip, exits 0)"
}

# US-069: a rung opted out with `skip` gave no reason, so nothing asked again
# whether the opt-out still applied.
case_validate_skip_reason() {
  local d; new_fixture d
  printf '#!/bin/sh\necho "skip: no browser UI"\n' > "$d/.harness/e2e"
  chmod +x "$d/.harness/e2e"
  run bash "$d/scripts/validate.sh" e2e
  expect_rc 0 "validate.sh e2e (skip: <reason>)"
  expect_out "skip: rung 'e2e' opted out by its hook: no browser UI" "validate.sh e2e (skip: <reason>)"
  expect_no_out "warn:" "validate.sh e2e (skip: <reason>)"
  expect_no_out "skipped check(s)" "validate.sh e2e (skip: <reason>)"
  printf '#!/bin/sh\necho skip\n' > "$d/.harness/e2e"
  run bash "$d/scripts/validate.sh" e2e
  expect_rc 0 "validate.sh e2e (bare skip)"
  expect_out "opted out by its hook, with no reason" "validate.sh e2e (bare skip)"
  expect_out "warn: .harness/e2e opts out with a bare 'skip'" "validate.sh e2e (bare skip)"
  printf '#!/bin/sh\necho "skip: no browser UI"\nexit 2\n' > "$d/.harness/e2e"
  run bash "$d/scripts/validate.sh" e2e
  expect_rc 2 "validate.sh e2e (skip: <reason>, exits 2)"
  expect_out "hook exit 2" "validate.sh e2e (skip: <reason>, exits 2)"
}

# US-025: a hook that skipped a check made the rung read `passed` like a full
# run (ledger skipped-gate-reads-green).
case_validate_skip_line_counted() {
  local d; new_fixture d
  printf '#!/bin/sh\necho "ok: a"\necho "skip: tool-x not installed"\necho "skip: tool-y not installed"\nexit 0\n' > "$d/.harness/integration"
  chmod +x "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 0 "validate.sh integration (two skip: lines, exit 0)"
  expect_out "=== validate:integration passed with 2 skipped check(s) ===" "validate.sh integration (two skip: lines, exit 0)"
  expect_out "skipped: skip: tool-x not installed" "validate.sh integration (two skip: lines, exit 0)"
  expect_out "skipped: skip: tool-y not installed" "validate.sh integration (two skip: lines, exit 0)"
  expect_no_out "=== validate:integration passed ===" "validate.sh integration (two skip: lines, exit 0)"
  printf '#!/bin/sh\necho "skip: lint not installed"\necho "ok: suite"\n' > "$d/.harness/quick"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 0 "validate.sh quick (one skip: line)"
  expect_out "=== validate:quick passed with 1 skipped check(s) ===" "validate.sh quick (one skip: line)"
  expect_out "skipped: skip: lint not installed" "validate.sh quick (one skip: line)"
}

# US-042: tests/run.sh reports an unrunnable case as `n/a:`, not `skip:`, so the
# US-025 collector did not see it and a rung whose cases were all n/a still read
# a plain `passed` (ledger skipped-gate-reads-green, 5th recurrence).
case_validate_na_line_counted() {
  local d; new_fixture d
  printf '#!/bin/sh\necho "ok: a"\necho "n/a: tree-sitter-language-pack not installed"\nexit 0\n' > "$d/.harness/integration"
  chmod +x "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 0 "validate.sh integration (one n/a: line, exit 0)"
  expect_out "=== validate:integration passed with 1 skipped check(s) ===" "validate.sh integration (one n/a: line, exit 0)"
  expect_out "skipped: n/a: tree-sitter-language-pack not installed" "validate.sh integration (one n/a: line, exit 0)"
  expect_no_out "=== validate:integration passed ===" "validate.sh integration (one n/a: line, exit 0)"
  # Both prefixes count toward the one total.
  printf '#!/bin/sh\necho "skip: lint not installed"\necho "n/a: no Python 3.9+ on PATH"\necho "ok: suite"\n' > "$d/.harness/quick"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 0 "validate.sh quick (one skip: and one n/a: line)"
  expect_out "=== validate:quick passed with 2 skipped check(s) ===" "validate.sh quick (one skip: and one n/a: line)"
  expect_out "skipped: n/a: no Python 3.9+ on PATH" "validate.sh quick (one skip: and one n/a: line)"
}

case_validate_no_skip_line() {
  local d; new_fixture d
  printf '#!/bin/sh\necho "ok: all checks ran"\n' > "$d/.harness/integration"
  chmod +x "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 0 "validate.sh integration (no skip: line)"
  expect_out "=== validate:integration passed ===" "validate.sh integration (no skip: line)"
  expect_no_out "skipped" "validate.sh integration (no skip: line)"
  printf '#!/bin/sh\necho "ok: suite"\n' > "$d/.harness/quick"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 0 "validate.sh quick (no skip: line)"
  expect_out "=== validate:quick passed ===" "validate.sh quick (no skip: line)"
  expect_no_out "skipped" "validate.sh quick (no skip: line)"
}

case_validate_skip_line_fails() {
  local d; new_fixture d
  printf '#!/bin/sh\necho "skip: tool-x not installed"\nexit 4\n' > "$d/.harness/integration"
  chmod +x "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 1 "validate.sh integration (skip: line, exit 4)"
  expect_out "hook exit 4" "validate.sh integration (skip: line, exit 4)"
  expect_no_out "passed" "validate.sh integration (skip: line, exit 4)"
}

# d2f9157: packets inside docs/stories/epics/E01-*/ were never validated.
case_epic_packet_missing_status() {
  local d; new_fixture d
  mkdir -p "$d/docs/stories/epics/E01-demo"
  printf '# US-901 Demo\n\n## Acceptance Criteria\n\n- AC1: x\n' > "$d/docs/stories/epics/E01-demo/US-901-demo.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (epic packet without Status)"
  expect_out "docs/stories/epics/E01-demo/US-901-demo.md: missing '## Status'" "harness-check (epic packet without Status)"
}

# Ledger crlf-committed-from-windows-edit (count 3): files edited on Windows
# were committed with CRLF, and nothing failed, as harness-check reads CRLF on
# purpose. No file this repository tracks may hold CRLF in the index, and the
# .gitattributes rule stores docs/**/*.md with LF whatever the editor wrote.
# The allowlist: a story's <ID>-artifacts/ folder (the new-story.sh ID shape,
# any prefix) keeps captured output byte for byte (two US-055 run captures hold
# mixed endings); a folder that only ends in -artifacts/ is not exempt.
crlf_in_index() {  # $1 = repo; prints each tracked path whose index copy has CRLF
  git -C "$1" ls-files --eol |
    awk -F '\t' '$1 ~ /^i[/](crlf|mixed)[[:space:]]/ && $2 !~ /(^|[/])[A-Za-z][A-Za-z0-9_]*-[0-9]+-artifacts[/]/ { print $2 }'
}
case_no_committed_crlf() {
  local r found
  new_repo r
  cp "$ROOT/.gitattributes" "$r/"
  mkdir -p "$r/docs/a"
  printf 'x\r\ny\r\n' > "$r/notes.txt"
  printf 'x\r\ny\r\n' > "$r/docs/a/b.md"
  mkdir -p "$r/docs/stories/US-900-artifacts" "$r/docs/stories/epics/E01-x/BUG-002-artifacts" "$r/tools/build-artifacts"
  printf 'x\r\ny\n' > "$r/docs/stories/US-900-artifacts/run.json"
  printf 'x\r\ny\n' > "$r/docs/stories/epics/E01-x/BUG-002-artifacts/log.txt"
  printf 'x\r\ny\r\n' > "$r/tools/build-artifacts/env.sh"
  git -C "$r" -c core.safecrlf=false add -A
  found="$(crlf_in_index "$r")" || case_fail "git ls-files --eol failed in the fixture"
  [ "$found" = "$(printf 'notes.txt\ntools/build-artifacts/env.sh')" ] ||
    case_fail "fixture: expected notes.txt and tools/build-artifacts/env.sh with CRLF in the index (docs/a/b.md stored with LF, the <ID>-artifacts captures allowed, build-artifacts/ not), got: $(printf '%s' "$found" | tr '\n' ' ')"
  found="$(crlf_in_index "$ROOT")" || case_fail "git ls-files --eol failed in $ROOT"
  [ -z "$found" ] ||
    case_fail "tracked with CRLF in the index: $(printf '%s' "$found" | tr '\n' ' '); convert each to LF and git add it again"
}

# 8ea0076: a trailing \r on the manifest marker lines made the manifest parse
# capture nothing. MSYS gawk strips \r on read, which hides the defect on Git
# Bash; an awk shim with BINMODE=3 keeps \r there, as every other awk does.
case_crlf_manifest_and_packet() {
  local d real_awk; new_fixture d
  real_awk="$(command -v awk)"
  mkdir -p "$d/.shim"
  printf '#!/usr/bin/env bash\nexec "%s" -v BINMODE=3 "$@"\n' "$real_awk" > "$d/.shim/awk"
  chmod +x "$d/.shim/awk"
  to_crlf "$d/scripts/install-harness.sh"
  cat > "$d/docs/stories/US-902-crlf.md" <<'EOF'
# US-902 Crlf

## Status

todo

## Acceptance Criteria

- AC1: x

## Declared Files

```files
docs/x.md
```
EOF
  to_crlf "$d/docs/stories/US-902-crlf.md"
  run env PATH="$d/.shim:$PATH" bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (CRLF manifest + CRLF packet, CR-preserving awk)"
  printf '# US-903 Crlf\n\n## Acceptance Criteria\n\n- AC1: x\n' > "$d/docs/stories/US-903-crlf.md"
  to_crlf "$d/docs/stories/US-903-crlf.md"
  run env PATH="$d/.shim:$PATH" bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (CRLF packet without Status)"
  expect_out "US-903-crlf.md: missing '## Status'" "harness-check (CRLF packet without Status)"
}

# 452b78e: a non-numeric budget printed shell errors and false warnings.
case_budget_non_numeric() {
  local d n; new_fixture d
  run env HARNESS_BUDGET_SKILL=abc bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (HARNESS_BUDGET_SKILL=abc)"
  n="$(printf '%s\n' "$OUT" | grep -c "^warn: HARNESS_BUDGET_SKILL='abc' is not a whole number" || true)"
  [ "$n" -eq 1 ] || case_fail "harness-check (HARNESS_BUDGET_SKILL=abc): expected 1 'warn:' line for the bad value, got $n"
  expect_no_out "integer expression expected" "harness-check (HARNESS_BUDGET_SKILL=abc)"
  expect_no_out "over budget (abc)" "harness-check (HARNESS_BUDGET_SKILL=abc)"
}

# f6a9d40: shipped files cited decision records the installer does not ship.
case_decision_citation() {
  local d; new_fixture d
  cp "$d/docs/GLOSSARY.md" "$d/glossary.orig"
  printf '\nSee docs/decisions/0008-tiers.md.\n' >> "$d/docs/GLOSSARY.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (shipped file cites docs/decisions/0008-*.md)"
  expect_out "docs/GLOSSARY.md:" "harness-check (shipped file cites docs/decisions/0008-*.md)"
  expect_out "cites decision record" "harness-check (shipped file cites docs/decisions/0008-*.md)"
  cp "$d/glossary.orig" "$d/docs/GLOSSARY.md"
  printf '\nThis follows Decision 0009.\n' >> "$d/docs/GLOSSARY.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (shipped file cites Decision 0009)"
  expect_out "cites decision record 'Decision 0009'" "harness-check (shipped file cites Decision 0009)"
  # Not citations: a number must have exactly 4 digits and not read as a year.
  cp "$d/glossary.orig" "$d/docs/GLOSSARY.md"
  printf '\nSee Decision 12345 and ADR 2026.\n' >> "$d/docs/GLOSSARY.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (shipped file mentions Decision 12345 and ADR 2026)"
  expect_no_out "cites decision record" "harness-check (shipped file mentions Decision 12345 and ADR 2026)"
}

# Shipped files cited this repository's story IDs, which mean nothing in a
# consumer repo. The example IDs US-001 and US-007 pass; files that do not ship
# and CLAUDE.md outside its HARNESS block are not checked.
case_story_id_citation() {
  local d; new_fixture d
  cp "$d/docs/GLOSSARY.md" "$d/glossary.orig"
  printf '\nUS-048 measured this.\n' >> "$d/docs/GLOSSARY.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (shipped doc cites US-048)"
  expect_out "docs/GLOSSARY.md:" "harness-check (shipped doc cites US-048)"
  expect_out "cites story ID 'US-048' of this repository" "harness-check (shipped doc cites US-048)"
  cp "$d/glossary.orig" "$d/docs/GLOSSARY.md"
  cp "$d/scripts/list-packets.sh" "$d/list-packets.orig"
  printf '\n# Lists the packets (US-075).\n' >> "$d/scripts/list-packets.sh"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (shipped script cites US-075)"
  expect_out "scripts/list-packets.sh:" "harness-check (shipped script cites US-075)"
  expect_out "cites story ID 'US-075'" "harness-check (shipped script cites US-075)"
  cp "$d/list-packets.orig" "$d/scripts/list-packets.sh"
  # A scout file ships only with --with-scout (SCOUT_FILES), and is checked too.
  [ -f "$d/scripts/scout-hook.sh" ] || case_fail "fixture: scripts/scout-hook.sh is missing"
  cp "$d/scripts/scout-hook.sh" "$d/scout-hook.orig"
  printf '\n# Scouts the repo (US-048).\n' >> "$d/scripts/scout-hook.sh"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (scout file cites US-048)"
  expect_out "scripts/scout-hook.sh:" "harness-check (scout file cites US-048)"
  expect_out "cites story ID 'US-048'" "harness-check (scout file cites US-048)"
  cp "$d/scout-hook.orig" "$d/scripts/scout-hook.sh"
  cp "$d/CLAUDE.md" "$d/claude.orig"
  awk '/<!-- HARNESS:END -->/ { print "See US-1234." } { print }' "$d/claude.orig" > "$d/CLAUDE.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (CLAUDE.md HARNESS block cites US-1234)"
  expect_out "CLAUDE.md:" "harness-check (CLAUDE.md HARNESS block cites US-1234)"
  expect_out "cites story ID 'US-1234'" "harness-check (CLAUDE.md HARNESS block cites US-1234)"
  # Not citations: the example IDs, a file that does not ship, CLAUDE.md
  # outside the block, and a word that only ends in US-.
  cp "$d/claude.orig" "$d/CLAUDE.md"
  printf '\nSee US-048.\n' >> "$d/CLAUDE.md"
  printf '\nBranch story/E07-US-007-login; packet US-001-short.md; BUS-123.\n' >> "$d/docs/GLOSSARY.md"
  printf 'Landed in US-048.\n' > "$d/notes.txt"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (example IDs, unshipped file, CLAUDE.md outside its block)"
  expect_no_out "cites story ID" "harness-check (example IDs, unshipped file, CLAUDE.md outside its block)"
}

# The citation rules read grep's exit code: a shipped file grep cannot read
# (exit 2) makes harness-check exit 2, as those rules did not run in full, unless
# another rule found a violation, which wins (exit 1). Nothing else in
# harness-check reads docs/GLOSSARY.md.
case_citation_unreadable_file() {
  local d w="harness-check (a shipped file grep cannot read)"
  new_fixture d
  chmod 000 "$d/docs/GLOSSARY.md"
  if [ -r "$d/docs/GLOSSARY.md" ]; then
    chmod 644 "$d/docs/GLOSSARY.md"
    not_applicable "chmod 000 leaves the file readable here (Windows, or root)"
  fi
  run bash "$d/scripts/harness-check.sh"
  expect_rc 2 "$w"
  expect_out "grep could not read a file the citation rules scan" "$w"
  expect_out "the check did not run in full" "$w"
  expect_no_out "harness-check passed" "$w"
  printf '\n# Lists the packets (US-075).\n' >> "$d/scripts/list-packets.sh"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "$w, and a citation elsewhere"
  expect_out "grep could not read a file the citation rules scan" "$w, and a citation elsewhere"
  expect_out "cites story ID 'US-075'" "$w, and a citation elsewhere"
  chmod 644 "$d/docs/GLOSSARY.md"
  # CLAUDE.md is read first for its managed block; unreadable, that read must
  # count as a rule that did not run, not skip the block.
  w="harness-check (CLAUDE.md cannot be read)"
  new_fixture d
  chmod 000 "$d/CLAUDE.md"
  run bash "$d/scripts/harness-check.sh"
  chmod 644 "$d/CLAUDE.md"
  expect_rc 2 "$w"
  expect_out "grep could not read a file the citation rules scan" "$w"
  expect_no_out "integer expression expected" "$w"
  expect_no_out "harness-check passed" "$w"
}

# A minimal story packet. $1 = path, $2 = status, $3 = Evidence body.
mk_packet() {
  [ -d "${1%/*}" ] || mkdir -p "${1%/*}"
  printf '# Demo\n\n## Status\n\n%s\n\n## Acceptance Criteria\n\n- AC1: x\n\n## Evidence\n\n%s\n' "$2" "$3" > "$1"
}

# US-044 (ledger duplicate-story-id): two sessions each opened a US-042 and
# harness-check passed. IDs repeat only across epics.
case_harness_check_duplicate_ids() {
  local d; new_fixture d
  mk_packet "$d/docs/stories/US-900-alpha.md" todo 'x'
  mk_packet "$d/docs/stories/US-900-beta.md" todo 'x'
  mk_packet "$d/docs/stories/US-900-gamma/execplan.md" todo 'x'
  mk_packet "$d/docs/stories/epics/E01-one/US-900-delta.md" todo 'x'
  mk_packet "$d/docs/stories/epics/E02-two/US-900-eps.md" todo 'x'
  mk_packet "$d/docs/stories/epics/E02-two/US-9001-wide.md" todo 'x'
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (US-900 three times at the top level)"
  expect_out "FAIL: docs/stories/US-900-beta.md: story ID US-900 is also used by docs/stories/US-900-alpha.md" "harness-check (two normal packets)"
  expect_out "FAIL: docs/stories/US-900-gamma/execplan.md: story ID US-900 is also used by docs/stories/US-900-alpha.md" "harness-check (normal packet and bundle)"
  expect_no_out "US-900-alpha.md: story ID" "harness-check (the first packet is not flagged)"
  expect_no_out "epics/" "harness-check (one ID per epic, and the same ID at the top level)"
  rm "$d/docs/stories/US-900-beta.md"; rm -r "$d/docs/stories/US-900-gamma"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (US-900 once at the top level and once in each of two epics)"
  mk_packet "$d/docs/stories/epics/E01-one/US-900-zeta.md" todo 'x'
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (US-900 twice in epic E01)"
  expect_out "FAIL: docs/stories/epics/E01-one/US-900-zeta.md: story ID US-900 is also used by docs/stories/epics/E01-one/US-900-delta.md" "harness-check (two packets in one epic)"
}

case_new_story_id_in_use() {
  local d; new_fixture d
  run bash "$d/scripts/new-story.sh" US-970 alpha
  expect_rc 0 "new-story.sh US-970 alpha"
  run bash "$d/scripts/new-story.sh" US-970 beta
  expect_rc 1 "new-story.sh US-970 beta"
  expect_out "Error: ID 'US-970' is already used by 'docs/stories/US-970-alpha.md'" "new-story.sh US-970 beta"
  if [ -e "$d/docs/stories/US-970-beta.md" ] || [ -e "$d/docs/stories/US-970-beta.workpad.md" ]; then case_fail "new-story.sh US-970 beta wrote a file"; fi
  run bash "$d/scripts/new-story.sh" US-971 alpha --high-risk
  expect_rc 0 "new-story.sh US-971 alpha --high-risk"
  run bash "$d/scripts/new-story.sh" US-971 beta
  expect_rc 1 "new-story.sh US-971 beta"
  expect_out "Error: ID 'US-971' is already used by 'docs/stories/US-971-alpha'" "new-story.sh US-971 beta"
  run bash "$d/scripts/new-story.sh" US-970 gamma --high-risk
  expect_rc 1 "new-story.sh US-970 gamma --high-risk"
  [ ! -e "$d/docs/stories/US-970-gamma" ] || case_fail "new-story.sh US-970 gamma --high-risk made the bundle"
  run bash "$d/scripts/new-story.sh" US-97 alpha
  expect_rc 0 "new-story.sh US-97 alpha (US-970 is another ID)"
  # The same slug in the other lane is a second packet (supervise US-044).
  run bash "$d/scripts/new-story.sh" US-970 alpha --high-risk
  expect_rc 1 "new-story.sh US-970 alpha --high-risk after the normal packet"
  expect_out "Error: ID 'US-970' is already used by 'docs/stories/US-970-alpha.md'" "new-story.sh US-970 alpha --high-risk"
  [ ! -e "$d/docs/stories/US-970-alpha" ] || case_fail "new-story.sh US-970 alpha --high-risk made the bundle"
  run bash "$d/scripts/new-story.sh" US-971 alpha
  expect_rc 1 "new-story.sh US-971 alpha after the bundle"
  expect_out "Error: ID 'US-971' is already used by 'docs/stories/US-971-alpha'" "new-story.sh US-971 alpha"
  mkdir -p "$d/docs/stories/US-972-artifacts"
  run bash "$d/scripts/new-story.sh" US-972 alpha
  expect_rc 0 "new-story.sh US-972 alpha (an artifacts folder is no packet)"
}

# --- US-096: PR mode for a protected main branch ---------------------------------

# No .harness/git-mode is ff mode, the flow of every repository before PR mode;
# `ff` written out is the same. A slug for start is a usage error in ff mode,
# as any third argument was.
case_git_mode_absent_is_ff() {
  local d; new_fixture d
  [ ! -e "$d/.harness/git-mode" ] || case_fail "the fixture holds .harness/git-mode; no file must be the default"
  run bash "$d/scripts/new-story.sh" US-960 alpha
  expect_rc 0 "new-story.sh US-960 alpha (no git-mode)"
  expect_no_out "PR mode" "new-story.sh US-960 alpha (no git-mode)"
  run bash "$d/scripts/new-story.sh" US-960 beta
  expect_rc 1 "new-story.sh US-960 beta (no git-mode)"
  expect_out "pick the next free ID" "new-story.sh US-960 beta (no git-mode)"
  d="$(mk_wt_repo)"
  wt "$d" start US-101 alpha
  expect_rc 2 "start US-101 alpha (no git-mode: no slug)"
  expect_out "usage: story-worktree.sh start|path|remove <ID>" "start US-101 alpha (no git-mode)"
  mkdir -p "$d/.harness"; printf 'ff\n' > "$d/.harness/git-mode"
  wt "$d" start US-101
  expect_rc 0 "start US-101 (git-mode ff)"
  expect_out "branch: story/US-101-alpha" "start US-101 (git-mode ff)"
  expect_no_out "note:" "start US-101 (git-mode ff)"
  wt "$d" start US-104
  expect_rc 1 "start US-104 (git-mode ff: packet not pushed)"
  expect_out "commit the packet there and push it first" "start US-104 (git-mode ff)"
}

# Any other value fails closed in both scripts, naming the two values, and
# writes nothing: a typo never falls back to the other flow.
case_git_mode_unknown_fails_closed() {
  local d v
  new_fixture d
  mkdir -p "$d/.harness"
  for v in trunk 'ff\npr' '' PR; do
    printf '%b\n' "$v" > "$d/.harness/git-mode"
    run bash "$d/scripts/new-story.sh" US-961 alpha
    expect_rc 1 "new-story.sh (git-mode '$v')"
    expect_out "write ff (stories land on the main branch by push) or pr (each story lands by a pull request)" "new-story.sh (git-mode '$v')"
    [ ! -e "$d/docs/stories/US-961-alpha.md" ] || case_fail "new-story.sh (git-mode '$v') wrote the packet"
  done
  d="$(mk_wt_repo)"
  mkdir -p "$d/.harness"; printf 'trunk\n' > "$d/.harness/git-mode"
  wt "$d" start US-101
  expect_rc 1 "start US-101 (git-mode trunk)"
  expect_out ".harness/git-mode holds 'trunk' — write ff" "start US-101 (git-mode trunk)"
  [ "$(wt_count "$d")" -eq 1 ] || case_fail "start US-101 (git-mode trunk) made a worktree"
  wt "$d" remove US-101
  expect_rc 1 "remove US-101 (git-mode trunk)"
  expect_out ".harness/git-mode holds 'trunk'" "remove US-101 (git-mode trunk)"
}

# PR mode: the ID is a tracker key, a taken one is refused with the tracker as
# the fix, and the packet is to be committed on the story branch.
case_new_story_pr_mode() {
  local d; new_fixture d
  mkdir -p "$d/.harness"; printf 'pr\r\n' > "$d/.harness/git-mode"
  run bash "$d/scripts/new-story.sh" PROJ-123 login-form
  expect_rc 0 "new-story.sh PROJ-123 login-form (pr)"
  expect_out "PR mode: commit it on the story branch" "new-story.sh PROJ-123 login-form (pr)"
  [ -f "$d/docs/stories/PROJ-123-login-form.md" ] || case_fail "new-story.sh PROJ-123 (pr) wrote no packet"
  run bash "$d/scripts/new-story.sh" PROJ-123 other --high-risk
  expect_rc 1 "new-story.sh PROJ-123 other (pr, ID taken)"
  expect_out "Error: ID 'PROJ-123' is already used by 'docs/stories/PROJ-123-login-form.md' — take the story's own key from your tracker" "new-story.sh PROJ-123 other (pr)"
  expect_no_out "pick the next free ID" "new-story.sh PROJ-123 other (pr)"
  run bash "$d/scripts/new-story.sh" PROJ-124 bundle --high-risk
  expect_rc 0 "new-story.sh PROJ-124 bundle --high-risk (pr)"
  expect_out "PR mode: commit it on the story branch" "new-story.sh PROJ-124 bundle --high-risk (pr)"
}

# PR mode: start names the branch from a packet on main, the story's branch, or
# the slug, and checks no Blocked By without a packet; remove takes a branch the
# host squash-merged, and refuses one it has not merged.
case_story_worktree_pr_mode() {
  local d w sq; d="$(mk_wt_repo)"; w="$d.wt/PROJ-1-login"
  mkdir -p "$d/.harness"; printf 'pr\n' > "$d/.harness/git-mode"
  wt "$d" start PROJ-1
  expect_rc 1 "start PROJ-1 (pr: no packet, no branch, no slug)"
  expect_out "no packet for PROJ-1 on origin/main and no story branch yet — in PR mode, name the branch" "start PROJ-1 (pr)"
  wt "$d" start PROJ-1 Login_Form
  expect_rc 1 "start PROJ-1 Login_Form (pr)"
  expect_out "slug 'Login_Form' should be kebab-case" "start PROJ-1 Login_Form (pr)"
  wt "$d" start PROJ-1 login
  expect_rc 0 "start PROJ-1 login (pr)"
  expect_out "branch: story/PROJ-1-login" "start PROJ-1 login (pr)"
  expect_out "note: no packet for PROJ-1 on origin/main yet, so its ## Blocked By is not checked" "start PROJ-1 login (pr)"
  [ "$(git -C "$d" rev-parse story/PROJ-1-login)" = "$(git -C "$d" rev-parse origin/main)" ] \
    || case_fail "start PROJ-1 login (pr): the branch does not start at origin/main"
  wt "$d" start PROJ-1
  expect_rc 0 "start PROJ-1 again (pr: the name from the branch)"
  expect_out "branch: story/PROJ-1-login" "start PROJ-1 again (pr)"
  [ "$(wt_count "$d")" -eq 2 ] || case_fail "start PROJ-1 again (pr): expected 2 worktrees, got $(wt_count "$d")"
  wt "$d" start PROJ-1 signup
  expect_rc 1 "start PROJ-1 signup (pr: another slug)"
  expect_out "PROJ-1 already has the branch story/PROJ-1-login" "start PROJ-1 signup (pr)"
  wt "$d" start US-101 wrong
  expect_rc 1 "start US-101 wrong (pr: packet on main)"
  expect_out "the packet of US-101 on origin/main is US-101-alpha" "start US-101 wrong (pr)"
  wt "$d" start US-101 alpha
  expect_rc 0 "start US-101 alpha (pr: packet on main)"
  expect_out "branch: story/US-101-alpha" "start US-101 alpha (pr)"
  expect_no_out "note:" "start US-101 alpha (pr)"
  # The story's work on its branch, not merged yet: remove refuses.
  printf 'x\n' > "$w/new.txt"
  git -C "$w" add new.txt
  gcommit "$w" work
  wt "$d" remove PROJ-1
  expect_rc 1 "remove PROJ-1 (pr: not merged)"
  expect_out "story/PROJ-1-login: cannot tell that its changes are on origin/main — either its pull request is not merged yet" "remove PROJ-1 (pr: not merged)"
  [ -f "$w/new.txt" ] || case_fail "remove PROJ-1 (pr: not merged): the worktree is gone"
  git -C "$d" merge-tree --write-tree HEAD HEAD >/dev/null 2>&1 \
    || not_applicable "git merge-tree --write-tree needs git 2.38 or later"
  # The host squashes the branch into main: one new commit with the branch's tree.
  sq="$(git -C "$d" -c user.name=tests -c user.email=tests@example.invalid commit-tree -p origin/main -m squash 'story/PROJ-1-login^{tree}')"
  git -C "$d" push -q origin "$sq:refs/heads/main"
  wt "$d" remove PROJ-1
  expect_rc 0 "remove PROJ-1 (pr: squash-merged by the host)"
  expect_out "removed:" "remove PROJ-1 (pr: squash-merged)"
  [ ! -e "$w" ] || case_fail "remove PROJ-1 (pr: squash-merged): the folder is still there"
  if git -C "$d" rev-parse --verify -q story/PROJ-1-login >/dev/null; then
    case_fail "remove PROJ-1 (pr: squash-merged): the branch is still there"
  fi
}

# --- US-098: PR-mode and deviations.sh defects from the Phase 21 backfill --------

# Only blanks and line ends around the word are ignored: a blank inside it
# fails closed. A UTF-8 BOM (PowerShell 5.1's Out-File -Encoding utf8) is
# dropped; UTF-16 (its default) is refused, naming the encoding, in both scripts.
case_git_mode_blanks_and_encoding() {
  local d v
  new_fixture d
  mkdir -p "$d/.harness"
  for v in 'p\nr' 'f f' 'p\tr'; do
    printf '%b\n' "$v" > "$d/.harness/git-mode"
    run bash "$d/scripts/new-story.sh" US-962 alpha
    expect_rc 1 "new-story.sh (git-mode '$v')"
    expect_out "write ff (stories land on the main branch by push) or pr" "new-story.sh (git-mode '$v')"
  done
  printf ' \t pr \r\n\n' > "$d/.harness/git-mode"
  run bash "$d/scripts/new-story.sh" PROJ-962 alpha
  expect_rc 0 "new-story.sh (git-mode ' pr ' with blanks around)"
  expect_out "PR mode: commit it on the story branch" "new-story.sh (git-mode ' pr ')"
  printf '\357\273\277pr\r\n' > "$d/.harness/git-mode"
  run bash "$d/scripts/new-story.sh" PROJ-963 alpha
  expect_rc 0 "new-story.sh (git-mode pr after a UTF-8 BOM)"
  expect_out "PR mode: commit it on the story branch" "new-story.sh (git-mode pr after a UTF-8 BOM)"
  printf '\377\376p\000r\000\r\000\n\000' > "$d/.harness/git-mode"
  run bash "$d/scripts/new-story.sh" PROJ-964 alpha
  expect_rc 1 "new-story.sh (git-mode in UTF-16LE)"
  expect_out ".harness/git-mode holds NUL bytes (UTF-16?" "new-story.sh (git-mode in UTF-16LE)"
  expect_out "save it as UTF-8 or ASCII" "new-story.sh (git-mode in UTF-16LE)"
  [ ! -e "$d/docs/stories/PROJ-964-alpha.md" ] || case_fail "new-story.sh (git-mode in UTF-16LE) wrote the packet"
  d="$(mk_wt_repo)"
  mkdir -p "$d/.harness"
  printf 'p\000r\000' > "$d/.harness/git-mode"
  wt "$d" start US-101
  expect_rc 1 "start US-101 (git-mode in UTF-16LE, no BOM)"
  expect_out ".harness/git-mode holds NUL bytes (UTF-16?" "start US-101 (git-mode in UTF-16LE)"
  printf 'f f\n' > "$d/.harness/git-mode"
  wt "$d" start US-101
  expect_rc 1 "start US-101 (git-mode 'f f')"
  expect_out ".harness/git-mode holds 'f f' — write ff" "start US-101 (git-mode 'f f')"
  printf '\357\273\277ff\n' > "$d/.harness/git-mode"
  wt "$d" start US-101
  expect_rc 0 "start US-101 (git-mode ff after a UTF-8 BOM)"
  expect_out "branch: story/US-101-alpha" "start US-101 (git-mode ff after a UTF-8 BOM)"
}

# new-story.sh and story-worktree.sh each carry read_git_mode, so each runs on
# its own; the two bodies must stay the same letter for letter.
case_git_mode_reader_one() {
  local a b
  a="$(sed -n '/^read_git_mode() {$/,/^}$/p' "$BASE/scripts/new-story.sh")"
  b="$(sed -n '/^read_git_mode() {$/,/^}$/p' "$BASE/scripts/story-worktree.sh")"
  [ -n "$a" ] && [ -n "$b" ] \
    || case_fail "no read_git_mode() { ... } in scripts/new-story.sh or scripts/story-worktree.sh; this case no longer finds the copies"
  [ "$a" = "$b" ] \
    || case_fail "read_git_mode differs between scripts/new-story.sh and scripts/story-worktree.sh — make the two copies the same"
}

# An empty third argument is a usage error, as before PR mode, in both modes;
# the usage line names the slug form.
case_story_worktree_empty_slug() {
  local d; d="$(mk_wt_repo)"
  wt "$d" start US-101 ""
  expect_rc 2 "start US-101 '' (ff)"
  expect_out "usage: story-worktree.sh start|path|remove <ID>" "start US-101 '' (ff)"
  expect_out "story-worktree.sh start <ID> <slug>" "start US-101 '' (ff: the slug form)"
  mkdir -p "$d/.harness"; printf 'pr\n' > "$d/.harness/git-mode"
  wt "$d" start PROJ-1 ""
  expect_rc 2 "start PROJ-1 '' (pr)"
  [ "$(wt_count "$d")" -eq 1 ] || case_fail "start with an empty slug made a worktree"
}

# PR mode: a story branch that is only on origin (pushed from another clone) is
# the story's branch: start checks it out tracking origin, with or without its
# slug, and refuses a slug that names another branch.
case_story_worktree_pr_remote_branch() {
  local d c up; d="$(mk_wt_repo)"
  mkdir -p "$d/.harness"; printf 'pr\n' > "$d/.harness/git-mode"
  c="$(git -C "$d" -c user.name=tests -c user.email=tests@example.invalid commit-tree -p origin/main -m other-clone 'origin/main^{tree}')"
  git -C "$d" push -q origin "$c:refs/heads/story/PROJ-7-login" "$c:refs/heads/story/PROJ-8-signup"
  wt "$d" start PROJ-7
  expect_rc 0 "start PROJ-7 (pr: branch only on origin)"
  expect_out "branch: story/PROJ-7-login" "start PROJ-7 (pr: branch only on origin)"
  [ "$(git -C "$d" rev-parse -q --verify story/PROJ-7-login)" = "$c" ] \
    || case_fail "start PROJ-7 (pr: branch only on origin): the local branch is not at origin's commit"
  up="$(git -C "$d" rev-parse --abbrev-ref 'story/PROJ-7-login@{upstream}' 2>/dev/null)" || true
  [ "$up" = origin/story/PROJ-7-login ] \
    || case_fail "start PROJ-7 (pr: branch only on origin): upstream is '$up', not origin/story/PROJ-7-login"
  wt "$d" start PROJ-8 other
  expect_rc 1 "start PROJ-8 other (pr: origin has story/PROJ-8-signup)"
  expect_out "PROJ-8 already has the branch origin/story/PROJ-8-signup" "start PROJ-8 other (pr)"
  wt "$d" start PROJ-8 signup
  expect_rc 0 "start PROJ-8 signup (pr: branch only on origin)"
  expect_out "branch: story/PROJ-8-signup" "start PROJ-8 signup (pr)"
  up="$(git -C "$d" rev-parse --abbrev-ref 'story/PROJ-8-signup@{upstream}' 2>/dev/null)" || true
  [ "$up" = origin/story/PROJ-8-signup ] \
    || case_fail "start PROJ-8 signup (pr): upstream is '$up', not origin/story/PROJ-8-signup"
  [ "$(wt_count "$d")" -eq 3 ] || case_fail "start (pr: branches only on origin): expected 3 worktrees, got $(wt_count "$d")"
}

# pr_fixture <repo> <slug>: PR mode, a clone of origin at <repo>.c whose main
# holds notes.txt (1 2 3 4, one per line), and story PROJ-2's worktree on
# branch story/PROJ-2-<slug> started from that main. Prints the worktree path.
pr_fixture() {
  local d="$1" c="$1.c"
  mkdir -p "$d/.harness"; printf 'pr\n' > "$d/.harness/git-mode"
  git clone -q -b main "$d.origin" "$c"
  printf '1\n2\n3\n4\n' > "$c/notes.txt"
  git -C "$c" add notes.txt
  gcommit "$c" notes
  git -C "$c" push -q origin HEAD:main
  wt "$d" start PROJ-2 "$2"
  [ "$RC" -eq 0 ] || case_fail "start PROJ-2 $2 (pr): $OUT"
  printf '%s\n' "$d.wt/PROJ-2-$2"
}
# pr_main_commit <repo> <message> <notes.txt content>: a commit on origin's main.
pr_main_commit() {
  git -C "$1.c" pull -q --ff-only origin main
  printf '%b' "$3" > "$1.c/notes.txt"
  git -C "$1.c" add notes.txt
  gcommit "$1.c" "$2"
  git -C "$1.c" push -q origin HEAD:main
}
# pr_squash <repo> <branch> [tree]: the host squashes <branch> onto origin's
# main (tree: the branch's, or the one given).
pr_squash() {
  local sq
  git -C "$1" fetch -q origin
  sq="$(git -C "$1" -c user.name=tests -c user.email=tests@example.invalid commit-tree -p origin/main -m squash "${3:-$2^{tree\}}")"
  git -C "$1" push -q origin "$sq:refs/heads/main"
}

# PR mode: once the host squashed the branch, later changes to main next to the
# story's lines (the next close-out's matrix row) do not make remove refuse it.
case_story_worktree_pr_merged_main_moved() {
  local d w; d="$(mk_wt_repo)"
  git -C "$d" merge-tree --write-tree HEAD HEAD >/dev/null 2>&1 \
    || not_applicable "git merge-tree --write-tree needs git 2.38 or later"
  w="$(pr_fixture "$d" edit)"
  printf '1\n2b\n3\n4\n' > "$w/notes.txt"; git -C "$w" add notes.txt; gcommit "$w" one
  printf 'x\n' > "$w/new.txt"; git -C "$w" add new.txt; gcommit "$w" two
  pr_squash "$d" story/PROJ-2-edit
  pr_main_commit "$d" next '1\n2b\n3c\n4\n'
  wt "$d" remove PROJ-2
  expect_rc 0 "remove PROJ-2 (pr: squash-merged, then main changed the next line)"
  expect_out "removed:" "remove PROJ-2 (pr: squash-merged, main moved)"
  if git -C "$d" rev-parse --verify -q story/PROJ-2-edit >/dev/null; then
    case_fail "remove PROJ-2 (pr: squash-merged, main moved): the branch is still there"
  fi
}

# PR mode: a merge driver in .gitattributes (union here; a merge=ours with its
# driver alike) must not make an unmerged branch read as merged: remove refuses
# when a changed path has one, and the refusal names both possibilities.
case_story_worktree_pr_merge_driver() {
  local d w; d="$(mk_wt_repo)"
  git -C "$d" merge-tree --write-tree HEAD HEAD >/dev/null 2>&1 \
    || not_applicable "git merge-tree --write-tree needs git 2.38 or later"
  w="$(pr_fixture "$d" drop)"
  printf '1\n3\n4\n' > "$w/notes.txt"; git -C "$w" add notes.txt; gcommit "$w" drop-2
  pr_main_commit "$d" other '1\n2m\n3\n4\n'
  printf 'notes.txt merge=union\n' > "$d/.gitattributes"
  wt "$d" remove PROJ-2
  expect_rc 1 "remove PROJ-2 (pr: not merged, notes.txt merge=union)"
  expect_out "cannot tell that its changes are on origin/main — either its pull request is not merged yet" "remove PROJ-2 (pr: merge=union)"
  expect_out "or origin/main changed the same lines since the merge" "remove PROJ-2 (pr: merge=union)"
  git -C "$d" rev-parse --verify -q story/PROJ-2-drop >/dev/null \
    || case_fail "remove PROJ-2 (pr: merge=union): the unmerged branch was deleted"
  [ -f "$w/notes.txt" ] || case_fail "remove PROJ-2 (pr: merge=union): the worktree is gone"
}

# PR mode: remove decides from git alone. A gh on PATH that says the pull
# request with this head is merged does not make remove delete a branch whose
# changes are not on main (gh may answer for another base or repository).
case_story_worktree_pr_gh_ignored() {
  local d w bin tip; d="$(mk_wt_repo)"; bin="$d.bin"
  w="$(pr_fixture "$d" host)"
  printf '1\n2b\n3\n4\n' > "$w/notes.txt"; git -C "$w" add notes.txt; gcommit "$w" one
  tip="$(git -C "$d" rev-parse story/PROJ-2-host)"
  mkdir -p "$bin"
  printf '#!/bin/sh\necho "%s"\n' "$tip" > "$bin/gh"; chmod +x "$bin/gh"
  PATH="$bin:$PATH" wt "$d" remove PROJ-2
  expect_rc 1 "remove PROJ-2 (pr: not merged, a gh on PATH says merged)"
  expect_out "cannot tell that its changes are on origin/main" "remove PROJ-2 (pr: gh says merged)"
  git -C "$d" rev-parse --verify -q story/PROJ-2-host >/dev/null \
    || case_fail "remove PROJ-2 (pr: gh says merged): the unmerged branch was deleted"
}

# PR mode: a change that differs from main's only in whitespace is not merged.
# The host took d: 3 nested under b:, the author then made it top-level; a
# patch-id (which ignores whitespace) would match the two.
case_story_worktree_pr_whitespace_change() {
  local d w; d="$(mk_wt_repo)"
  w="$(pr_fixture "$d" cfg)"
  printf 'b:\n  c: 2\n  d: 3\n' > "$w/cfg.yml"; git -C "$w" add cfg.yml; gcommit "$w" cfg
  pr_squash "$d" story/PROJ-2-cfg
  printf 'b:\n  c: 2\nd: 3\n' > "$w/cfg.yml"; git -C "$w" add cfg.yml; gcommit "$w" cfg --amend
  wt "$d" remove PROJ-2
  expect_rc 1 "remove PROJ-2 (pr: main has d: 3 nested, the branch top-level)"
  expect_out "cannot tell that its changes are on origin/main" "remove PROJ-2 (pr: whitespace-only difference)"
  git -C "$d" rev-parse --verify -q story/PROJ-2-cfg >/dev/null \
    || case_fail "remove PROJ-2 (pr: whitespace-only difference): the unmerged branch was deleted"
}

# ff mode never takes a squash: the branch's commits must be on the main branch.
case_story_worktree_ff_refuses_squash() {
  local d w; d="$(mk_wt_repo)"; w="$d.wt/US-101-alpha"
  wt "$d" start US-101
  expect_rc 0 "start US-101 (ff)"
  printf 'x\n' > "$w/new.txt"; git -C "$w" add new.txt; gcommit "$w" work
  pr_squash "$d" story/US-101-alpha
  wt "$d" remove US-101
  expect_rc 1 "remove US-101 (ff: squash-merged)"
  expect_out "story/US-101-alpha has commits that are not on origin/main" "remove US-101 (ff: squash-merged)"
  git -C "$d" rev-parse --verify -q story/US-101-alpha >/dev/null \
    || case_fail "remove US-101 (ff: squash-merged): the branch was deleted"
}

# Linux caps one environment string at 128 KiB (E2BIG), so the workpad list does
# not travel in an environment variable: 1,500 workpads with long names list.
case_deviations_many_workpads() {
  local d i s
  [ "$(uname -s)" = Linux ] || not_applicable "the 128 KiB cap on one environment string is Linux's"
  new_fixture d
  s="$(printf '%080d' 0 | tr 0 x)"
  for ((i = 1000; i < 2500; i++)); do
    printf '# W\n\n## Deviations\n\nNone.\n' > "$d/docs/stories/US-$i-$s.workpad.md"
  done
  printf '# W\n\n## Deviations\n\n### D1 — late (status: open)\n\n- Crosses invariant: x\n' > "$d/docs/stories/US-2600-$s.workpad.md"
  run bash "$d/scripts/deviations.sh"
  expect_rc 0 "deviations.sh (1,501 workpads)"
  expect_out "US-2600 D1 open | late | invariant: x" "deviations.sh (1,501 workpads)"
}

# US-019 (ledger status-gate-prose): a done packet still read "Pending".
case_status_gate_pending_evidence() {
  local d; new_fixture d
  mk_packet "$d/docs/stories/US-904-demo.md" "done" 'Pending.'
  mk_packet "$d/docs/stories/US-905-hr/execplan.md" "done" '- pending'
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (done packets with Pending Evidence)"
  expect_out "US-904-demo.md: status is done but '## Evidence' still reads Pending" "harness-check (done normal packet, Pending Evidence)"
  expect_out "US-905-hr/execplan.md: status is done but '## Evidence' still reads Pending" "harness-check (done execplan, Pending Evidence)"
  mk_packet "$d/docs/stories/US-904-demo.md" in_progress 'Pending.'
  printf '# Workpad\n' > "$d/docs/stories/US-904-demo.workpad.md"
  mk_packet "$d/docs/stories/US-905-hr/execplan.md" "done" 'Pushed: a..b. Nothing pending.'
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (in_progress Pending; done with real Evidence)"
}

# US-019 (ledger status-gate-prose, 0a00ac2): a backlog item was set
# implemented while its story was in_progress.
case_status_gate_backlog_claim() {
  local d; new_fixture d
  mk_packet "$d/docs/stories/US-906-demo.md" in_progress 'Pending.'
  printf '# Workpad\n' > "$d/docs/stories/US-906-demo.workpad.md"
  cp "$d/docs/HARNESS_BACKLOG.md" "$d/backlog.orig"
  printf '\n## Missing Harness Capability\n\n### Title\n\nDemo Claim\n\n### Status\n\nimplemented (US-906,\ndocs/stories/US-906-demo.md).\n' >> "$d/docs/HARNESS_BACKLOG.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (backlog implemented, story in_progress)"
  expect_out "docs/HARNESS_BACKLOG.md: 'Demo Claim' is implemented but names US-906, which is in_progress" "harness-check (backlog implemented, story in_progress)"
  cp "$d/backlog.orig" "$d/docs/HARNESS_BACKLOG.md"
  printf '\n## Missing Harness Capability\n\n### Title\n\nDemo Claim\n\n### Status\n\nproposed (US-906)\n' >> "$d/docs/HARNESS_BACKLOG.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (backlog proposed, story in_progress)"
  printf '\n## Missing Harness Capability\n\n### Title\n\nDone Claim\n\n### Status\n\nimplemented (US-906)\n' >> "$d/docs/HARNESS_BACKLOG.md"
  mk_packet "$d/docs/stories/US-906-demo.md" "done" 'Pushed: a..b.'
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (backlog implemented, story done)"
}

# US-019 (ledger status-gate-prose, 0a00ac2): ROADMAP ticked a story that
# was in_progress. The ID sits on a continuation line of the item.
case_status_gate_roadmap_claim() {
  local d; new_fixture d
  mk_packet "$d/docs/stories/US-907-demo.md" human_review 'Pushed: a..b.'
  cp "$d/docs/ROADMAP.md" "$d/roadmap.orig"
  printf '\n- [x] **Demo** (normal), done.\n  Story: docs/stories/US-907-demo.md.\n' >> "$d/docs/ROADMAP.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (ROADMAP [x], story human_review)"
  expect_out "names US-907, which is human_review" "harness-check (ROADMAP [x], story human_review)"
  expect_out "docs/ROADMAP.md:" "harness-check (ROADMAP [x], story human_review)"
  cp "$d/roadmap.orig" "$d/docs/ROADMAP.md"
  printf '\n- [ ] **Demo** (normal).\n  Story: docs/stories/US-907-demo.md.\n' >> "$d/docs/ROADMAP.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (ROADMAP [ ], story human_review)"
  printf '\n- [x] **Unknown** (normal). Story: US-999.\n' >> "$d/docs/ROADMAP.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (ROADMAP [x] names a story with no packet)"
  rm "$d/docs/ROADMAP.md" "$d/docs/HARNESS_BACKLOG.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (no ROADMAP, no backlog)"
}

# A closure claim may name a story of any ID shape scripts/new-story.sh accepts
# (BUG-012), not only US-<n>; an ID glued to a word ("xBUG-012") names nothing.
case_status_gate_claim_any_id_shape() {
  local d; new_fixture d
  mk_packet "$d/docs/stories/BUG-012-crash.md" in_progress 'Pending.'
  printf '# Workpad\n' > "$d/docs/stories/BUG-012-crash.workpad.md"
  cp "$d/docs/ROADMAP.md" "$d/roadmap.orig"
  cp "$d/docs/HARNESS_BACKLOG.md" "$d/backlog.orig"
  printf '\n- [x] **Crash fix** (normal). Story: BUG-012.\n' >> "$d/docs/ROADMAP.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (ROADMAP [x] names BUG-012, in_progress)"
  expect_out "names BUG-012, which is in_progress" "harness-check (ROADMAP [x] names BUG-012, in_progress)"
  cp "$d/roadmap.orig" "$d/docs/ROADMAP.md"
  printf '\n- [x] **Other** (normal). Story: xBUG-012, BUG-0120.\n' >> "$d/docs/ROADMAP.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (ROADMAP [x] names xBUG-012 and BUG-0120, no such packets)"
  cp "$d/roadmap.orig" "$d/docs/ROADMAP.md"
  printf '\n## Missing Harness Capability\n\n### Title\n\nCrash Claim\n\n### Status\n\nimplemented (fix/BUG-012)\n' >> "$d/docs/HARNESS_BACKLOG.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (backlog implemented names BUG-012, in_progress)"
  expect_out "docs/HARNESS_BACKLOG.md: 'Crash Claim' is implemented but names BUG-012, which is in_progress" "harness-check (backlog implemented names BUG-012)"
  mk_packet "$d/docs/stories/BUG-012-crash.md" "done" 'Pushed: a..b.'
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (backlog implemented names BUG-012, done)"
}

# Backlog "Status-Gate Check Misses Common Spellings": each spelling of a
# Pending Evidence line slipped past US-019. A fenced Pending is an example.
case_status_gate_pending_spellings() {
  local d id; new_fixture d
  mk_packet "$d/docs/stories/US-910-demo.md" "done" 'Pending review'
  mk_packet "$d/docs/stories/US-911-demo.md" "done" 'Pending: CI run'
  mk_packet "$d/docs/stories/US-912-demo.md" "done" '**Pending**'
  mk_packet "$d/docs/stories/US-913-demo.md" "done" '_Pending_'
  mk_packet "$d/docs/stories/US-914-demo.md" "done" '* Pending'
  mk_packet "$d/docs/stories/US-915-demo.md" "done" "$(printf 'Pushed: a..b.\n\n~~~text\nPending\n~~~')"
  mk_packet "$d/docs/stories/US-916-demo.md" "done" 'Pendingly reviewed: a..b.'
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (done packets, Pending spellings)"
  for id in 910 911 912 913 914; do
    expect_out "US-$id-demo.md: status is done but '## Evidence' still reads Pending" "harness-check (done US-$id, Pending spelling)"
  done
  expect_no_out "US-915-demo.md" "harness-check (done, Pending only inside a fence)"
  expect_no_out "US-916-demo.md" "harness-check (done, Evidence word starting Pending)"
}

# US-045 (ledger status-gate-prose, supervise US-044): a packet reached
# human_review while its Evidence still read "Pending.".
case_status_gate_pending_in_review() {
  local d st; new_fixture d
  mk_packet "$d/docs/stories/US-930-demo.md" human_review 'Pending.'
  mk_packet "$d/docs/stories/US-931-demo.md" merging '**Pending**: CI run'
  mk_packet "$d/docs/stories/US-932-hr/execplan.md" human_review '- pending'
  mk_packet "$d/docs/stories/US-933-demo.md" human_review "$(printf 'quick: 12/12.\n\n~~~text\nPending\n~~~')"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (in-review packets with Pending Evidence)"
  expect_out "US-930-demo.md: status is human_review but '## Evidence' still reads Pending — record the proof (validation commands and results), or move the story to rework" "harness-check (human_review packet, Pending Evidence)"
  expect_out "US-931-demo.md: status is merging but '## Evidence' still reads Pending — record the proof (validation commands and results), or move the story to blocked until it is" "harness-check (merging packet, Pending Evidence)"
  expect_out "US-932-hr/execplan.md: status is human_review but '## Evidence' still reads Pending" "harness-check (human_review execplan, Pending Evidence)"
  expect_no_out "US-933-demo.md" "harness-check (human_review, Pending only inside a fence)"
  expect_no_out "still reads Pending — record the proof (commands, pushed range, CI run)" "harness-check (in-review packets get the review message)"
  rm -f "$d/docs/stories/US-931-demo.md" "$d/docs/stories/US-933-demo.md"
  rm -f "$d/docs/stories/US-932-hr/execplan.md"
  for st in todo in_progress rework blocked; do
    mk_packet "$d/docs/stories/US-930-demo.md" "$st" 'Pending.'
    printf '# Workpad\n' > "$d/docs/stories/US-930-demo.workpad.md"
    run bash "$d/scripts/harness-check.sh"
    expect_rc 0 "harness-check ($st packet with Pending Evidence)"
  done
  mk_packet "$d/docs/stories/US-930-demo.md" human_review 'quick: 12/12. Pushed range: pending until merging.'
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (human_review with real Evidence)"
}

# US-056 (backlog "A Gate Fix Hint Names a Transition the State Machine Does Not
# Have"; widened by US-062 to deviation-scan notes and new-story.sh): print each
# message (viol/warn/note/log) in scripts $2... that tells the agent to change a
# story's status to one the State Machine table in $1 does not allow from the
# status the message fires on. The message must name that status ("status is <s>",
# "on a <s> story", "in <s>, but", "<n> stories are <s>") and the target ("move the
# story [back] to <s>", "move all but one to <s>", "set Status to <s>").
# Plain awk: CI's awk is mawk, so match() with RSTART, no capture groups.
status_hint_errors() {
  awk '
    FNR == 1 { file++ }
    file == 1 && /^### / { sm = ($0 ~ /^### State Machine[[:space:]]*$/); next }
    file == 1 && sm && /^\| `[a-z_]+` \| `[a-z_]+` \|/ { split($0, c, "`"); ok[c[2] SUBSEP c[4]] = 1; next }
    file >= 2 && /(viol|warn|note|log) "/ && /([Mm]ove the story|[Mm]ove all but one|[Ss]et Status to)/ {
      at = FILENAME ": line " FNR ": "
      from = ""
      if (match($0, /status is [a-z_]+/)) from = substr($0, RSTART + 10, RLENGTH - 10)
      else if (match($0, /on a [a-z_]+ story/)) from = substr($0, RSTART + 5, RLENGTH - 11)
      else if (match($0, /in [a-z_]+, but/)) from = substr($0, RSTART + 3, RLENGTH - 8)
      else if (match($0, /stories are [a-z_]+/)) from = substr($0, RSTART + 12, RLENGTH - 12)
      if (from == "") { print at "the hint does not name the status it fires on"; next }
      if (!match($0, /([Mm]ove (the story|all but one) (back )?to|[Ss]et Status to) [a-z_]+/)) { print at "the hint names no status to move to"; next }
      n = split(substr($0, RSTART, RLENGTH), w, " "); to = w[n]
      if (!((from SUBSEP to) in ok) && !(("any" SUBSEP to) in ok)) print at from " -> " to " is not in the State Machine"
    }
  ' "$@"
}

case_status_hints_follow_state_machine() {
  local d; new_fixture d
  OUT="$(status_hint_errors "$d/docs/HARNESS.md" "$d/scripts/harness-check.sh" \
    "$d/.harness/deviation-scan.example" "$d/scripts/new-story.sh")"
  [ -z "$OUT" ] || case_fail "status hints outside the State Machine: $OUT"
  # US-062: the old deviation-scan note and the old new-story line, put back, are caught.
  sed 's/Move all but one to blocked,/Move all but one out of in_progress,/' \
    "$d/.harness/deviation-scan.example" > "$d/old-scan"
  OUT="$(status_hint_errors "$d/docs/HARNESS.md" "$d/old-scan")"
  expect_out "the hint names no status to move to" "status hints (old deviation-scan note)"
  sed 's/ (+ workpad); its status is todo\. Set Status/ (+ workpad). Set Status/' \
    "$d/scripts/new-story.sh" > "$d/old-new-story"
  OUT="$(status_hint_errors "$d/docs/HARNESS.md" "$d/old-new-story")"
  expect_out "the hint does not name the status it fires on" "status hints (old new-story line)"
  # Each old hint, put back, is caught.
  sed -e 's/or move the story to rework"/or move the story back to in_progress"/' \
      -e 's/(commands, pushed range, CI run), or move the story to blocked until it is"/(commands, pushed range, CI run), or move the story out of done"/' \
      -e 's|from docs/templates/story.workpad.md"|from docs/templates/story.workpad.md, or move the story back to todo"|' \
      -e 's/status is merging but/the story is not done but/' \
      "$d/scripts/harness-check.sh" > "$d/old.sh"
  OUT="$(status_hint_errors "$d/docs/HARNESS.md" "$d/old.sh")"
  expect_out "human_review -> in_progress is not in the State Machine" "status hints (old human_review hint)"
  expect_out "in_progress -> todo is not in the State Machine" "status hints (old missing-workpad hint)"
  expect_out "the hint names no status to move to" "status hints (old done hint)"
  expect_out "the hint does not name the status it fires on" "status hints (a hint that names no status)"
  # A table without the row a hint needs fails it, so the table is what is read.
  grep -v "^| \`human_review\` | \`rework\` |" "$d/docs/HARNESS.md" > "$d/harness.md"
  OUT="$(status_hint_errors "$d/harness.md" "$d/scripts/harness-check.sh")"
  expect_out "human_review -> rework is not in the State Machine" "status hints (row removed from the table)"
}

# Same backlog item: Implemented / **implemented** / _implemented_ slipped past.
case_status_gate_backlog_spellings() {
  local d id; new_fixture d
  for id in 920 921 922; do
    mk_packet "$d/docs/stories/US-$id-demo.md" human_review 'Pushed: a..b.'
  done
  {
    printf '\n## Missing Harness Capability\n\n### Title\n\nCap Claim\n\n### Status\n\nImplemented (US-920)\n'
    printf '\n## Missing Harness Capability\n\n### Title\n\nBold Claim\n\n### Status\n\n**implemented** (US-921)\n'
    printf '\n## Missing Harness Capability\n\n### Title\n\nItalic Claim\n\n### Status\n\n_implemented_ (US-922)\n'
  } >> "$d/docs/HARNESS_BACKLOG.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (backlog implemented spellings, stories human_review)"
  expect_out "'Cap Claim' is implemented but names US-920" "harness-check (backlog Implemented)"
  expect_out "'Bold Claim' is implemented but names US-921" "harness-check (backlog **implemented**)"
  expect_out "'Italic Claim' is implemented but names US-922" "harness-check (backlog _implemented_)"
}

# Backlog "HARNESS_BACKLOG.md Grows Without Bound": the live backlog has a
# line budget, and archived items still face the closure-claim rule.
case_backlog_budget_and_archive() {
  local d; new_fixture d
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (default backlog budget)"
  expect_no_out "warn: docs/HARNESS_BACKLOG.md" "harness-check (default backlog budget)"
  run env HARNESS_BUDGET_BACKLOG=10 bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (HARNESS_BUDGET_BACKLOG=10)"
  expect_out "over budget (10). Move implemented and rejected items to docs/HARNESS_BACKLOG_ARCHIVE.md" "harness-check (HARNESS_BUDGET_BACKLOG=10)"
  mk_packet "$d/docs/stories/US-940-demo.md" human_review 'Pushed: a..b.'
  printf '# Archive\n\n## Missing Harness Capability\n\n### Title\n\nArchived Claim\n\n### Status\n\nimplemented (US-940)\n' > "$d/docs/HARNESS_BACKLOG_ARCHIVE.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (archived implemented item, story human_review)"
  expect_out "docs/HARNESS_BACKLOG_ARCHIVE.md: 'Archived Claim' is implemented but names US-940, which is human_review" "harness-check (archived implemented item, story human_review)"
}

# Same backlog item: '*' and numbered task bullets slipped past; a fenced
# '- [x]' is an example and must not count.
case_status_gate_roadmap_spellings() {
  local d id; new_fixture d
  for id in 930 931 932 933; do
    mk_packet "$d/docs/stories/US-$id-demo.md" human_review 'Pushed: a..b.'
  done
  cat >> "$d/docs/ROADMAP.md" <<'EOF'

* [x] **Star** (tiny). Story: US-930.

1. [x] **Numbered** (tiny).
   Story: US-931.

~~~markdown
- [x] **Tilde fence** (tiny). Story: US-932.
~~~

```markdown
- [x] **Backtick fence** (tiny). Story: US-933.
```
EOF
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (ROADMAP [x] spellings, stories human_review)"
  expect_out "names US-930, which is human_review" "harness-check (ROADMAP '* [x]')"
  expect_out "names US-931, which is human_review" "harness-check (ROADMAP '1. [x]', ID on continuation)"
  expect_no_out "US-932" "harness-check (ROADMAP [x] inside a ~~~ fence)"
  expect_no_out "US-933" "harness-check (ROADMAP [x] inside a backtick fence)"
}

# --- .harness/deviation-scan.example -------------------------------------------

# A repo on branch main with the hook installed as .harness/deviation-scan and
# one base commit; prints its path. A copy of its template when there is one
# (US-092): nothing in its .git names its path.
mk_scan_repo() {
  local d
  if tpl_src scan; then copy_template "${TPL_SRC%$'\n'}" repo; return 0; fi
  new_repo d
  git -C "$d" symbolic-ref HEAD refs/heads/main
  mkdir -p "$d/.harness" "$d/docs/stories" "$d/src" "$d/scripts"
  cp "$BASE/.harness/deviation-scan.example" "$d/.harness/deviation-scan"
  cp "$BASE/scripts/list-packets.sh" "$d/scripts/"
  printf 'base\n' > "$d/README.md"
  git -C "$d" add -A
  gcommit "$d" base
  printf '%s\n' "$d"
}

mk_scan_packet() {  # $1 = path, $2 = status, rest = declared files
  local f="$1" s="$2" fence; shift 2
  printf -v fence '\140\140\140'
  { printf '# Demo\n\n## Status\n\n%s\n\n## Declared Files\n\n%sfiles\n' "$s" "$fence"
    printf '%s\n' "$@"
    printf '%s\n' "$fence"
  } > "$f"
}

# US-011 (ledger l1-scan-noop-on-main): on main the scan found no story and
# passed a committed `# HACK` in an undeclared file.
case_deviation_scan_main_workpad_base() {
  local d; d="$(mk_scan_repo)"
  mk_scan_packet "$d/docs/stories/US-901-demo.md" in_progress src/b.py
  git -C "$d" add -A
  gcommit "$d" story
  printf 'HEAD: %s\n' "$(git -C "$d" rev-parse --short HEAD)" > "$d/docs/stories/US-901-demo.workpad.md"
  printf '# HACK quick\n' > "$d/src/a.py"
  git -C "$d" add src/a.py
  gcommit "$d" work
  git -C "$d" update-ref refs/remotes/origin/main HEAD
  run bash "$d/.harness/deviation-scan"
  expect_rc 1 "deviation-scan (main, pushed, HACK in undeclared file)"
  expect_out "from workpad HEAD" "deviation-scan (base from the workpad SHA)"
  expect_out "workaround marker added without a DEVIATION: note in src/a.py" "deviation-scan (marker finding)"
  expect_out "## Declared Files: src/a.py" "deviation-scan (undeclared finding)"
  mk_scan_packet "$d/docs/stories/US-902-demo.md" in_progress
  run bash "$d/.harness/deviation-scan"
  expect_rc 2 "deviation-scan (two stories in_progress)"
  expect_out "2 stories are in_progress" "deviation-scan (two stories in_progress)"
}

# d7a7892: an untracked, declared file with `# FIXME` passed until committed.
case_deviation_scan_untracked_markers() {
  local d; d="$(mk_scan_repo)"
  mk_scan_packet "$d/docs/stories/US-901-demo.md" in_progress src/d.py
  git -C "$d" add -A
  gcommit "$d" story
  printf 'HEAD: %s\n' "$(git -C "$d" rev-parse --short HEAD)" > "$d/docs/stories/US-901-demo.workpad.md"
  printf 'x = 1\n# FIXME later\n' > "$d/src/d.py"
  run bash "$d/.harness/deviation-scan"
  expect_rc 1 "deviation-scan (untracked declared file with FIXME)"
  expect_out "workaround marker added without a DEVIATION: note in src/d.py" "deviation-scan (untracked marker)"
  printf 'x = 1\n# FIXME later DEVIATION: ratified\n' > "$d/src/d.py"
  run bash "$d/.harness/deviation-scan"
  expect_rc 0 "deviation-scan (untracked marker with DEVIATION: note)"
  expect_out "deviation-scan: clean." "deviation-scan (untracked marker with DEVIATION: note)"
  printf 'z = 3\n' > "$d/src/e.py"
  run bash "$d/.harness/deviation-scan"
  expect_rc 1 "deviation-scan (undeclared untracked file)"
  expect_out "## Declared Files: src/e.py" "deviation-scan (undeclared untracked file)"
}

# 5172d10: a consumer on master with a stale origin/main got a base from the
# stale branch and false findings (DienChan).
case_deviation_scan_fallback_base() {
  local d; d="$(mk_scan_repo)"
  git -C "$d" update-ref refs/remotes/origin/main HEAD
  git -C "$d" branch -q -m main master
  printf '// HACK old\n' > "$d/src/old.js"
  git -C "$d" add src/old.js
  gcommit "$d" pre-story
  git -C "$d" update-ref refs/remotes/origin/master HEAD
  git -C "$d" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/master
  git -C "$d" checkout -q -b story/US-903-demo
  mk_scan_packet "$d/docs/stories/US-903-demo.md" in_progress src/new.js
  printf 'const ok = 1;\n' > "$d/src/new.js"
  git -C "$d" add -A
  gcommit "$d" story
  run bash "$d/.harness/deviation-scan"
  expect_rc 0 "deviation-scan (origin/HEAD -> origin/master, stale origin/main)"
  expect_out "from merge-base with origin/master" "deviation-scan (base from origin/HEAD)"
  git -C "$d" symbolic-ref --delete refs/remotes/origin/HEAD
  run bash "$d/.harness/deviation-scan"
  expect_rc 0 "deviation-scan (no origin/HEAD, local master)"
  expect_out "from merge-base with master" "deviation-scan (base from local master)"
  run env DEVIATION_MAIN=origin/main bash "$d/.harness/deviation-scan"
  expect_rc 1 "deviation-scan (DEVIATION_MAIN=origin/main)"
  expect_out "note in src/old.js" "deviation-scan (DEVIATION_MAIN selects the stale base)"
  run env DEVIATION_MAIN=nope bash "$d/.harness/deviation-scan"
  expect_rc 2 "deviation-scan (DEVIATION_MAIN=nope)"
  expect_out "DEVIATION_MAIN 'nope' is not a commit" "deviation-scan (DEVIATION_MAIN=nope)"
}

# US-020: epics each restart at US-001, so a story branch names the epic
# (story/E07-US-007-*). Before, that branch printed "no story id — skip" rc 0.
case_deviation_scan_epic_branch() {
  local d e; d="$(mk_scan_repo)"; e="$d/docs/stories/epics"
  # E070 and E7 are epics of their own (E, any number of digits, a dash): a
  # branch naming E07 takes neither, and a branch naming E7 or E070 takes its own.
  mkdir -p "$e/E02-billing" "$e/E07-auth" "$e/E070-misc/US-007-m" "$e/E7-old/US-007-o" "$e/E05-hr/US-007-big"
  mk_scan_packet "$e/E02-billing/US-007-pay.md" in_progress src/pay.js
  mk_scan_packet "$e/E07-auth/US-007-login.md" in_progress src/login.js
  mk_scan_packet "$e/E070-misc/US-007-m/execplan.md" in_progress
  mk_scan_packet "$e/E7-old/US-007-o/execplan.md" in_progress
  mk_scan_packet "$e/E05-hr/US-007-big/execplan.md" in_progress src/big.js
  mk_scan_packet "$d/docs/stories/US-011-solo.md" in_progress
  git -C "$d" add -A
  gcommit "$d" packets
  git -C "$d" checkout -q -b story/E07-US-007-login
  printf 'const ok = 1;\n' > "$d/src/login.js"
  printf '// HACK quick\n' > "$d/src/x.js"
  git -C "$d" add -A
  gcommit "$d" work
  run bash "$d/.harness/deviation-scan"
  expect_rc 1 "deviation-scan (story/E07-US-007-login, HACK in undeclared file)"
  expect_out "story packet = docs/stories/epics/E07-auth/US-007-login.md" "deviation-scan (E07 packet, not E02/E070/E7)"
  expect_out "note in src/x.js" "deviation-scan (E07 marker finding)"
  expect_out "## Declared Files: src/x.js" "deviation-scan (E07 undeclared finding)"
  expect_no_out "Declared Files: src/login.js" "deviation-scan (src/login.js is declared in E07)"
  git -C "$d" checkout -q main
  git -C "$d" checkout -q -b story/E05-US-007-big
  mkdir -p "$d/src"
  printf 'const big = 1;\n' > "$d/src/big.js"
  git -C "$d" add -A
  gcommit "$d" big
  run bash "$d/.harness/deviation-scan"
  expect_rc 0 "deviation-scan (story/E05-US-007-big, bundle in an epic)"
  expect_out "story packet = docs/stories/epics/E05-hr/US-007-big" "deviation-scan (E05 bundle)"
  git -C "$d" checkout -q -b story/E09-US-007-y main
  run bash "$d/.harness/deviation-scan"
  expect_rc 2 "deviation-scan (story/E09-US-007-y, no packet in E09)"
  expect_out "no packet for US-007 in epic E09" "deviation-scan (no packet in E09)"
  git -C "$d" checkout -q -b story/E7-US-007-o main
  run bash "$d/.harness/deviation-scan"
  expect_out "story packet = docs/stories/epics/E7-old/US-007-o" "deviation-scan (story/E7-US-007-o, a one-digit epic)"
  git -C "$d" checkout -q -b story/E070-US-007-m main
  run bash "$d/.harness/deviation-scan"
  expect_out "story packet = docs/stories/epics/E070-misc/US-007-m" "deviation-scan (story/E070-US-007-m, a three-digit epic)"
  git -C "$d" checkout -q -b story/US-007-plain main
  run bash "$d/.harness/deviation-scan"
  expect_rc 2 "deviation-scan (story/US-007-plain, ambiguous id)"
  expect_out "story/<epic>-US-007-<slug>" "deviation-scan (ambiguous id names the qualified branch)"
  git -C "$d" checkout -q -b story/US-011-solo main
  run bash "$d/.harness/deviation-scan"
  expect_rc 0 "deviation-scan (story/US-011-solo, unique id)"
  expect_out "story packet = docs/stories/US-011-solo.md" "deviation-scan (unique unqualified id)"
}

# US-064: a branch without an epic takes the one packet outside the epics, since
# an epic story's branch always names its epic. Two such packets stay ambiguous.
case_deviation_scan_top_level_shared_id() {
  local d e; d="$(mk_scan_repo)"; e="$d/docs/stories/epics"
  mkdir -p "$e/E07-auth" "$e/E08-pay"
  mk_scan_packet "$e/E07-auth/US-007-login.md" in_progress src/login.js
  mk_scan_packet "$e/E08-pay/US-007-pay.md" in_progress src/pay.js
  mk_scan_packet "$d/docs/stories/US-007-root.md" in_progress src/root.js
  git -C "$d" add -A
  gcommit "$d" packets
  git -C "$d" checkout -q -b story/US-007-root
  printf 'const root = 1;\n' > "$d/src/root.js"
  git -C "$d" add -A
  gcommit "$d" work
  run bash "$d/.harness/deviation-scan"
  expect_rc 0 "deviation-scan (story/US-007-root, epic packets share the id)"
  expect_out "story packet = docs/stories/US-007-root.md" "deviation-scan (the top-level packet)"
  expect_no_out "Declared Files: src/root.js" "deviation-scan (src/root.js is declared in the top-level packet)"
  git -C "$d" checkout -q main
  mkdir -p "$d/docs/stories/US-007-bundle"
  mk_scan_packet "$d/docs/stories/US-007-bundle/execplan.md" in_progress
  git -C "$d" add -A
  gcommit "$d" bundle
  git -C "$d" checkout -q -b story/US-007-two
  run bash "$d/.harness/deviation-scan"
  expect_rc 2 "deviation-scan (story/US-007-two, two top-level packets)"
  expect_out "several packets carry id US-007" "deviation-scan (two top-level packets)"
}

# 26c95be: a retired skill could ship again; a new skill could miss the manifest.
case_manifest_local_only_and_missing() {
  local d m; new_fixture d
  m="$d/scripts/install-harness.sh"
  cp "$m" "$d/install.orig"
  awk '{print} /^done <<.EOF.$/ {print ".claude/skills/harness-git-land/SKILL.md"}' "$d/install.orig" > "$m"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (local-only skill in manifest)"
  expect_out "manifest ships local-only skill '.claude/skills/harness-git-land/SKILL.md'" "harness-check (local-only skill in manifest)"
  cp "$d/install.orig" "$m"
  mkdir -p "$d/.claude/skills/harness-new"
  printf -- '---\nname: harness-new\ndescription: x\n---\n' > "$d/.claude/skills/harness-new/SKILL.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (new skill not in manifest)"
  expect_out "manifest is missing '.claude/skills/harness-new/SKILL.md'" "harness-check (new skill not in manifest)"
}

# US-022: only SKILL.md was checked, so a skill's references/*.md left out of
# the manifest passed green and consumers got a SKILL.md pointing nowhere.
case_manifest_skill_file_missing() {
  local d m; new_fixture d
  printf '# x\n' > "$d/.claude/skills/harness-gardener/references/x.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (skill reference file not in manifest)"
  expect_out "manifest is missing '.claude/skills/harness-gardener/references/x.md'" "harness-check (skill reference file not in manifest)"
  rm "$d/.claude/skills/harness-gardener/references/x.md"
  mkdir -p "$d/.claude/skills/harness-git-land/references"
  printf '# x\n' > "$d/.claude/skills/harness-git-land/references/x.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (file under a local-only skill, not in manifest)"
  m="$d/scripts/install-harness.sh"
  cp "$m" "$d/install.orig"
  awk '{print} /^done <<.EOF.$/ {print ".claude/skills/harness-git-land/references/x.md"}' "$d/install.orig" > "$m"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (local-only skill file in manifest)"
  expect_out "manifest ships local-only skill '.claude/skills/harness-git-land/references/x.md'" "harness-check (local-only skill file in manifest)"
}

# US-057 (backlog "A New Script Can Go Unshipped Unnoticed"): a file under
# scripts/ that neither the manifest nor SCOUT_FILES installs, and that is not
# listed as local-only, fails harness-check. In a git work tree only tracked
# files count, so __pycache__ or an editor swap file does not; outside one,
# every file does.
case_manifest_script_not_shipped() {
  local d m h; new_fixture d
  m="$d/scripts/install-harness.sh"; h="$d/scripts/harness-check.sh"
  cp "$m" "$d/install.orig"; cp "$h" "$d/check.orig"
  printf '#!/usr/bin/env bash\n' > "$d/scripts/x.sh"
  mkdir -p "$d/scripts/__pycache__"; printf 'x' > "$d/scripts/__pycache__/a.pyc"
  git -C "$d" add scripts/x.sh scripts/install-harness.sh scripts/harness-check.sh
  run bash "$h"
  expect_rc 1 "harness-check (unlisted tracked script)"
  expect_out "scripts/install-harness.sh: 'scripts/x.sh' is not installed downstream" "harness-check (unlisted tracked script)"
  expect_no_out "'scripts/install-harness.sh' is not installed downstream" "harness-check (the installer is local-only)"
  expect_no_out "__pycache__" "harness-check (untracked file under scripts/)"
  awk '{print} /^done <<.EOF.$/ {print "scripts/x.sh"}' "$d/install.orig" > "$m"
  run bash "$h"
  expect_rc 0 "harness-check (script in the manifest)"
  cp "$d/install.orig" "$m"
  awk '{print} /^ *local_only_scripts=\($/ {print "    scripts/x.sh"}' "$d/check.orig" > "$h"
  run bash "$h"
  expect_rc 0 "harness-check (script listed as local-only)"
  cp "$d/check.orig" "$h"; git -C "$d" rm -q --cached scripts/x.sh; rm "$d/scripts/x.sh"
  git -C "$d" add scripts/scout-enrich.py scripts/scout-hook.sh
  sed -e 's|^SCOUT_FILES=(scripts/scout-enrich.py scripts/scout-hook.sh)|SCOUT_FILES=(scripts/scout-enrich.py)|' "$d/install.orig" > "$m"
  run bash "$h"
  expect_rc 1 "harness-check (script dropped from SCOUT_FILES)"
  expect_out "'scripts/scout-hook.sh' is not installed downstream" "harness-check (script dropped from SCOUT_FILES)"
  expect_no_out "'scripts/scout-enrich.py' is not installed downstream" "harness-check (SCOUT_FILES entry still read)"
  cp "$d/install.orig" "$m"; rm -rf "$d/.git"
  run bash "$h"
  expect_rc 1 "harness-check (no git: every file counts)"
  expect_out "'scripts/__pycache__/a.pyc' is not installed downstream" "harness-check (no git: every file counts)"
}

# US-068: scripts/wsl-gate.sh runs a rung inside WSL on a copy of the checkout.
# Stub wsl.exe and wslpath run the WSL side locally, so this runs without WSL.
case_wsl_gate_copy_and_exit_codes() {
  local r b; new_repo r; b="$WORK/wslbin.$BASHPID"
  mkdir -p "$b" "$r/scripts"
  cat > "$b/wsl.exe" <<'EOF'
#!/usr/bin/env bash
unset MSYS_NO_PATHCONV
[ -z "${STUB_WSL_FAIL:-}" ] || { echo "stub: WSL failed to start"; exit 7; }
[ "$1" != -d ] || shift 2
[ "$1" != -e ] || shift
exec "$@"
EOF
  cat > "$b/wslpath" <<'EOF'
#!/usr/bin/env bash
p="${*: -1}"
if command -v cygpath >/dev/null 2>&1; then cygpath -u "$p"; else printf '%s\n' "$p"; fi
EOF
  chmod +x "$b/wsl.exe" "$b/wslpath"
  wg() {  # runs wsl-gate.sh from inside the repo with the stubs first on PATH
    PATH="${WG_PATH_PREFIX:-}$b:$PATH" WG_PWD="$r.pwd" run bash -c 'cd "$1" && exec bash scripts/wsl-gate.sh "${@:2}"' wsl-gate-case "$r" "$@"
  }
  cp "$ROOT/scripts/wsl-gate.sh" "$r/scripts/"
  # The rung reports what the copy holds and where it ran, then exits with rc's content.
  cat > "$r/scripts/validate.sh" <<'EOF'
#!/usr/bin/env bash
echo "rung=$1 jobs=${TESTS_JOBS:-} branch=$(git symbolic-ref -q --short HEAD)"
for f in mod staged untracked deleted ignored.log before.mv after.mv; do
  if [ -e "$f" ]; then echo "has $f=$(cat "$f")"; else echo "no $f"; fi
done
printf '%s\n' "$PWD" > "$WG_PWD"
exit "$(cat rc)"
EOF
  printf 'old\n' > "$r/mod"; printf 'old\n' > "$r/staged"; printf 'x\n' > "$r/deleted"
  printf 'mv\n' > "$r/before.mv"
  printf '*.log\n' > "$r/.gitignore"; printf '0\n' > "$r/rc"
  git -C "$r" checkout -q -b story/US-1-x
  git -C "$r" add -A; gcommit "$r" init
  printf 'new\n' > "$r/mod"; printf 'new\n' > "$r/staged"; git -C "$r" add staged
  printf 'u\n' > "$r/untracked"; rm "$r/deleted"; printf 'i\n' > "$r/ignored.log"
  git -C "$r" mv before.mv after.mv
  printf '5\n' > "$r/rc"
  TESTS_JOBS=3 wg integration
  expect_rc 5 "wsl-gate (a failing rung's exit code passes through)"
  expect_out "rung=integration jobs=3 branch=story/US-1-x" "wsl-gate (rung, TESTS_JOBS and branch reach the copy)"
  expect_out "has mod=new" "wsl-gate (an unstaged change reaches the copy)"
  expect_out "has staged=new" "wsl-gate (a staged change reaches the copy)"
  expect_out "has untracked=u" "wsl-gate (an untracked file reaches the copy)"
  expect_out "no deleted" "wsl-gate (a deleted file is deleted in the copy)"
  expect_out "no ignored.log" "wsl-gate (an ignored file stays out of the copy)"
  expect_out "no before.mv" "wsl-gate (a staged rename deletes its old path in the copy)"
  expect_out "has after.mv=mv" "wsl-gate (a staged rename's new path reaches the copy)"
  [ ! -e "$(cat "$r.pwd")" ] || case_fail "wsl-gate: the copy at $(cat "$r.pwd") was not removed"
  printf '0\n' > "$r/rc"
  wg
  expect_rc 0 "wsl-gate (a passing rung)"
  expect_out "rung=quick" "wsl-gate (the rung defaults to quick)"
  STUB_WSL_FAIL=1 wg
  expect_rc 2 "wsl-gate (WSL fails to start)"
  expect_out "stub: WSL failed to start" "wsl-gate (wsl.exe's own error is shown)"
  expect_out "The rung did not run; run it in Git Bash instead: bash scripts/validate.sh quick" "wsl-gate (WSL fails to start)"
  # A failure while building the copy, before WSL runs: exit 2 with the cause.
  local mk="$WORK/wslmk.$BASHPID"; mkdir -p "$mk"
  printf '#!/usr/bin/env bash\nexit 1\n' > "$mk/mktemp"; chmod +x "$mk/mktemp"
  WG_PATH_PREFIX="$mk:" wg
  expect_rc 2 "wsl-gate (mktemp fails)"
  expect_out "wsl-gate: FAIL — could not make the transfer folder (mktemp -d failed). The rung did not run" "wsl-gate (mktemp fails)"
}

# US-049: a skill with broken or incomplete frontmatter may never be offered to
# an agent, and no gate said so. A missing block or 'description' fails; a
# missing or other 'name', which Claude Code accepts, only warns.
case_harness_check_skill_frontmatter() {
  local d k w n s; new_fixture d; k="$d/.claude/skills"
  rm "$d/scripts/install-harness.sh"  # as in a consumer: no manifest has to list these skills
  skill() {  # $1 = folder (made by a mkdir below), $2 = SKILL.md, with printf %b escapes
    printf '%b' "$2" > "$k/$1/SKILL.md"
  }
  # One mkdir per group of skills, not one per skill (US-092).
  mkdir -p "$k"/{none,empty,late,open,noname,emptyname,nodesc,emptydesc,emptyblock,nesteddesc,nextkey,other}
  skill none       '# x\n'
  skill empty      ''
  skill late       '\n---\nname: late\ndescription: x\n---\n'
  skill open       '---\nname: open\ndescription: x\n\n# x\n'
  skill noname     '---\ndescription: x\n---\n'
  skill emptyname  '---\nname: ""\ndescription: x\n---\n'
  skill nodesc     '---\nname: nodesc\n---\n'
  skill emptydesc  '---\nname: emptydesc\ndescription:\n---\n'
  skill emptyblock '---\nname: emptyblock\ndescription: >\n\nlicense: MIT\n---\n'
  skill nesteddesc '---\nname: nesteddesc\nmetadata:\n  description: x\n---\n'
  # An empty block: the indented line belongs to the next key.
  skill nextkey    '---\nname: nextkey\ndescription: >\nmetadata:\n  a: b\n---\n'
  skill other      '---\nname: another\ndescription: x\n---\n'
  # The lines for the three skills whose 'name' alone is at fault.
  name_warns() {
    for s in noname emptyname; do
      expect_out "warn: .claude/skills/$s/SKILL.md: frontmatter 'name' is missing or empty — add 'name: $s'" "$w"
    done
    expect_out "warn: .claude/skills/other/SKILL.md: frontmatter name 'another' differs from its folder 'other' — set 'name: other'" "$w"
  }
  w="harness-check (broken frontmatter)"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "$w"
  for s in none empty late open; do
    expect_out "FAIL: .claude/skills/$s/SKILL.md: no closed frontmatter block — make '---' the first line" "$w"
  done
  for s in nodesc emptydesc emptyblock nesteddesc nextkey; do
    expect_out "FAIL: .claude/skills/$s/SKILL.md: frontmatter 'description' is missing or empty — add 'description: " "$w"
  done
  name_warns
  n="$(grep -c '^FAIL: ' <<< "$OUT" || true)"
  [ "$n" -eq 9 ] || case_fail "$w: expected 9 FAIL lines, got $n: $(grep '^FAIL: ' <<< "$OUT" | sed 's/ — .*//' | tr '\n' '|')"
  rm -rf "${k:?}"/{none,empty,late,open,nodesc,emptydesc,emptyblock,nesteddesc,nextkey}
  w="harness-check (only 'name' at fault)"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "$w"
  name_warns
  rm -rf "${k:?}"/{noname,emptyname,other}
  # The accepted forms, beside every skill this repository ships.
  mkdir -p "$k"/{quoted,single,comment,folded,literal,nextline,crlf,bom,noeol}
  skill quoted   '---\nname: "quoted"\ndescription: "a: b"\n---\n'
  skill single   "---\nname: 'single'\ndescription: 'x'\n---\n"
  skill comment  '---\nname: comment # the folder\ndescription: x # y\n---\n'
  skill folded   '---\nname: folded\ndescription: >-\n\n  x\nlicense: MIT\n---\n'
  skill literal  '---\nname: literal\ndescription: |\n  x\n---\n'
  skill nextline '---\ndescription:\n  x\n  y\nname: nextline\n---\n'
  skill crlf     '---\r\nname: crlf\r\ndescription: >\r\n  x\r\n---\r\n'
  skill bom      '\0357\0273\0277---\nname: bom\ndescription: x\n---\n'
  skill noeol    '---\nname: noeol\ndescription: x\n---'
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (accepted frontmatter forms)"
  expect_no_out "SKILL.md: frontmatter" "harness-check (accepted frontmatter forms)"
}

case_seed_list_matches_manifest() {
  local d a m; new_fixture d
  a="$d/docs/ADOPTION.md"; m="$d/scripts/install-harness.sh"
  cp "$a" "$d/adoption.orig"; cp "$m" "$d/install.orig"
  awk '{printf "%s\r\n", $0}' "$d/adoption.orig" > "$a"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (seeds block matches manifest, CRLF ADOPTION.md)"
  cp "$d/adoption.orig" "$a"
  awk '{print} /^done <<.EOF.$/ {print "docs/templates/story.md:docs/extra-seed.md"}' "$d/install.orig" > "$m"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (manifest seed missing from seeds block)"
  expect_out "seeds block is missing 'docs/extra-seed.md'" "harness-check (manifest seed missing from seeds block)"
  cp "$d/install.orig" "$m"
  awk '{print} /^ *```seeds$/ {print "  docs/not-a-seed.md"}' "$d/adoption.orig" > "$a"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (seeds block names a non-seed)"
  expect_out "seeds block names 'docs/not-a-seed.md'" "harness-check (seeds block names a non-seed)"
  awk '{sub(/```seeds$/, "```text")} {print}' "$d/adoption.orig" > "$a"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (no seeds block)"
  expect_out 'docs/ADOPTION.md: no ```seeds fenced block' "harness-check (no seeds block)"
}

# --- AC3: golden install --------------------------------------------------------

case_install_fresh_and_idempotent() {
  local d t; new_fixture d; new_repo t
  run bash "$d/scripts/install-harness.sh" --directory "$t" --yes
  expect_rc 0 "install-harness.sh --yes (fresh repo)"
  run bash "$t/scripts/harness-check.sh"
  expect_rc 0 "harness-check inside the fresh install"
  run bash "$t/scripts/validate.sh" quick
  expect_rc 0 "validate.sh quick inside the fresh install"
  expect_out "quick = harness-check only. Add .harness/quick (see .harness/quick.example)" "validate.sh quick inside the fresh install (no hook)"
  expect_no_out "harness-only repo" "validate.sh quick inside the fresh install (no hook)"
  [ ! -e "$t/.claude/skills/harness-git-land" ] || case_fail "fresh install: retired skill harness-git-land was installed"
  [ -f "$t/scripts/secret-scan.sh" ] || case_fail "fresh install: scripts/secret-scan.sh not installed"
  [ -f "$t/scripts/commit-lint.sh" ] || case_fail "fresh install: scripts/commit-lint.sh not installed"
  [ -f "$t/.claude/skills/harness-gardener/references/audit.md" ] || case_fail "fresh install: harness-gardener references/audit.md not installed"
  [ -f "$t/docs/templates/feature-map.md" ] || case_fail "fresh install: docs/templates/feature-map.md not installed"
  [ -f "$t/.claude/skills/harness-gardener/references/ablation.md" ] || case_fail "fresh install: harness-gardener references/ablation.md not installed"
  [ -f "$t/docs/EVIDENCE.md" ] || case_fail "fresh install: docs/EVIDENCE.md not installed, but the story templates and harness-supervise point to it"
  [ -f "$t/.claude/skills/harness-scout/SKILL.md" ] || case_fail "fresh install: harness-scout skill not installed (it ships without --with-scout)"
  [ ! -e "$t/tests" ] || case_fail "fresh install: repo-local tests/ was installed"
  [ ! -e "$t/.harness/quick" ] || case_fail "fresh install: repo-local .harness/quick was installed"
  git -C "$t" add -A
  gcommit "$t" "install"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --merge --yes
  expect_rc 0 "install-harness.sh --merge --yes (second run)"
  run git -C "$t" status --porcelain
  [ -z "$OUT" ] || case_fail "second install run is not idempotent: $(printf '%s' "$OUT" | head -n 3 | tr '\n' ' ')"
}

# US-017: a quoted "~/dir" installed into $HOME/~/dir.
case_install_tilde_target() {
  local d h; new_fixture d; h="$(mktemp -d "$WORK/home.XXXXXX")"
  run env HOME="$h" bash "$d/scripts/install-harness.sh" --directory \~/proj --yes
  expect_rc 0 "install-harness.sh --directory \"~/proj\""
  [ -f "$h/proj/scripts/harness-check.sh" ] || case_fail "\"~/proj\" did not install into \$HOME/proj"
  [ ! -e "$h/~" ] || case_fail "\"~/proj\" created a literal \$HOME/~ directory"
}

# US-017: a Windows drive path was read as relative. A stub cygpath stands in
# for the real one, so the case runs on every platform.
case_install_drive_target() {
  local d s t p; new_fixture d; s="$(mktemp -d "$WORK/stub.XXXXXX")"
  cat > "$s/cygpath" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$CYGPATH_LOG"
if [ -n "${CYGPATH_RC:-}" ]; then exit "$CYGPATH_RC"; fi
printf '%s\n' "$CYGPATH_OUT"
EOF
  chmod +x "$s/cygpath"
  for p in 'C:/proj' 'C:\proj'; do
    new_repo t
    run env PATH="$s:$PATH" CYGPATH_LOG="$s/log" CYGPATH_OUT="$t" \
      bash "$d/scripts/install-harness.sh" --directory "$p" --yes
    expect_rc 0 "install-harness.sh --directory '$p'"
    [ -f "$t/scripts/harness-check.sh" ] || case_fail "'$p' did not install into the cygpath -u result"
    grep -qxF -- "-u $p" "$s/log" || case_fail "'$p' was not converted with cygpath -u"
  done
  # A failing cygpath stops the install; it must not fall back to $PWD.
  new_repo t
  cd "$t"
  run env PATH="$s:$PATH" CYGPATH_LOG="$s/log" CYGPATH_RC=1 \
    bash "$d/scripts/install-harness.sh" --directory 'C:/nope' --yes
  expect_rc 1 "install-harness.sh --directory 'C:/nope' with a failing cygpath"
  expect_out "cygpath could not convert" "install-harness.sh with a failing cygpath"
  [ ! -e "$t/scripts" ] || case_fail "a failing cygpath installed into the current directory"
  # A backslash script path that cygpath cannot convert also stops the run.
  # On Windows "x\a" is the folder x/a; elsewhere it is one folder with a
  # backslash in its name. Either way the file keeps its name, so the
  # message trace (which keys on it) sees the run.
  if is_windows; then mkdir -p x/a; else mkdir 'x\a'; fi
  cp "$d/scripts/install-harness.sh" 'x\a/install-harness.sh'
  run env PATH="$s:$PATH" CYGPATH_LOG="$s/log" CYGPATH_RC=1 bash 'x\a/install-harness.sh' --yes
  expect_rc 1 "a backslash script path with a failing cygpath"
  expect_out "cygpath could not convert the script path" "a backslash script path with a failing cygpath"
}

# 1f76407: override moved a consumer's own docs/ and CLAUDE.md content away.
case_install_merge_keeps_own_content() {
  local d t; new_fixture d; new_repo t
  mkdir -p "$t/docs"
  printf '# My project\n\nKeep this line.\n' > "$t/CLAUDE.md"
  printf 'own doc\n' > "$t/docs/own.md"
  cp "$t/docs/own.md" "$WORK/own.$$"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --merge --yes
  expect_rc 0 "install-harness.sh --merge --yes (repo with own CLAUDE.md and docs/own.md)"
  cmp -s "$t/docs/own.md" "$WORK/own.$$" || case_fail "merge install changed docs/own.md"
  grep -qF 'Keep this line.' "$t/CLAUDE.md" || case_fail "merge install dropped CLAUDE.md content outside the managed block"
  grep -qF '# My project' "$t/CLAUDE.md" || case_fail "merge install dropped the CLAUDE.md heading outside the managed block"
  grep -qF '<!-- HARNESS:BEGIN -->' "$t/CLAUDE.md" || case_fail "merge install did not add the managed block to CLAUDE.md"
}

# US-028: --update refreshes changed managed files (backup first) and keeps
# seeds. The second run uses the remote code path (curl over file://).
case_install_update_keeps_seeds() {
  local d t r k f url seeds=(docs/TEST_MATRIX.md docs/ARCHITECTURE.md docs/stories/README.md docs/stories/backlog.md)
  new_fixture d; new_repo t
  run bash "$d/scripts/install-harness.sh" --directory "$t" --yes
  expect_rc 0 "install-harness.sh --yes (before update)"
  for f in "${seeds[@]}" docs/templates/story.md; do printf 'project line\n' >> "$t/$f"; done
  # As in an install from before a seed and a managed file were added (US-036).
  rm -f "$t/docs/GARDEN_LEDGER.md" "$t/docs/EVIDENCE.md" "$t/.claude/skills/harness-gardener/references/ablation.md"
  to_crlf "$t/docs/GLOSSARY.md"
  k="$(mktemp -d "$WORK/keep.XXXXXX")"
  for f in "${seeds[@]}" docs/GLOSSARY.md; do mkdir -p "$k/$(dirname "$f")"; cp "$t/$f" "$k/$f"; done

  run bash "$d/scripts/install-harness.sh" --directory "$t" --update --yes
  expect_rc 0 "install-harness.sh --update"
  expect_out "updated docs/templates/story.md (backup: .harness-backup/" "install-harness.sh --update"
  cmp -s "$d/docs/templates/story.md" "$t/docs/templates/story.md" || case_fail "--update did not replace the changed managed file docs/templates/story.md"
  grep -rqxF 'project line' "$t/.harness-backup" || case_fail "--update did not back up the replaced docs/templates/story.md"
  for f in "${seeds[@]}"; do
    cmp -s "$k/$f" "$t/$f" || case_fail "--update changed the seed $f"
  done
  cmp -s "$d/docs/templates/seed/GARDEN_LEDGER.md" "$t/docs/GARDEN_LEDGER.md" || case_fail "--update did not create the missing seed docs/GARDEN_LEDGER.md"
  cmp -s "$d/.claude/skills/harness-gardener/references/ablation.md" "$t/.claude/skills/harness-gardener/references/ablation.md" || case_fail "--update did not create the missing managed file references/ablation.md"
  cmp -s "$d/docs/EVIDENCE.md" "$t/docs/EVIDENCE.md" || case_fail "--update did not create the missing managed file docs/EVIDENCE.md"
  cmp -s "$k/docs/GLOSSARY.md" "$t/docs/GLOSSARY.md" || case_fail "--update rewrote docs/GLOSSARY.md, which differs from the source only in CRLF"
  [ -z "$(find "$t/.harness-backup" -name GLOSSARY.md)" ] || case_fail "--update backed up docs/GLOSSARY.md, which differs only in CRLF"

  # Remote source: only the changed file is updated, and it stays executable.
  r="$(mktemp -d "$WORK/remote.XXXXXX")"
  cp "$d/scripts/install-harness.sh" "$r/"
  printf '# old line\n' >> "$t/scripts/validate.sh"
  url="$d"
  if command -v cygpath >/dev/null 2>&1; then url="/$(cygpath -m "$d")"; fi
  run env HARNESS_SOURCE_BASE_URL="file://$url" bash "$r/install-harness.sh" --directory "$t" --update --yes
  expect_rc 0 "install-harness.sh --update (remote source)"
  expect_out "Created: 0, updated: 1," "install-harness.sh --update (remote source, second update run)"
  cmp -s "$d/scripts/validate.sh" "$t/scripts/validate.sh" || case_fail "--update (remote) did not replace scripts/validate.sh"
  [ -x "$t/scripts/validate.sh" ] || case_fail "--update (remote) left scripts/validate.sh not executable"
  for f in "${seeds[@]}"; do
    cmp -s "$k/$f" "$t/$f" || case_fail "--update (remote) changed the seed $f"
  done
}

# US-028: --update refuses a project this installer never set up.
case_install_update_needs_install() {
  local d t; new_fixture d; new_repo t
  mkdir -p "$t/docs"
  printf 'own doc map\n' > "$t/docs/README.md"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --update --yes
  expect_rc 1 "install-harness.sh --update (no docs/HARNESS.md)"
  expect_out "has no docs/HARNESS.md. Install first" "install-harness.sh --update (no docs/HARNESS.md)"
  [ "$(cat "$t/docs/README.md")" = "own doc map" ] || case_fail "--update without an install changed docs/README.md"
  [ ! -e "$t/CLAUDE.md" ] && [ ! -e "$t/scripts" ] || case_fail "--update without an install wrote files"
}

# A managed CLAUDE.md block that is already current is not listed as merged, in
# the dry run as in the real run; line endings do not count as a change.
case_install_update_current_claude_block() {
  local d t k mode; new_fixture d; new_repo t; k="$(mktemp "$WORK/claude.XXXXXX")"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --yes
  expect_rc 0 "install-harness.sh --yes (before update)"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --update --dry-run --yes
  expect_out "skip     CLAUDE.md (managed block already current)" "--update --dry-run (current block)"
  expect_out "Created: 0, updated: 0," "--update --dry-run (nothing to update)"
  to_crlf "$t/CLAUDE.md"; cp "$t/CLAUDE.md" "$k"
  for mode in --dry-run --yes; do
    run bash "$d/scripts/install-harness.sh" --directory "$t" --update --yes "$mode"
    expect_rc 0 "--update $mode (CRLF CLAUDE.md)"
    expect_out "skip     CLAUDE.md (managed block already current)" "--update $mode (CRLF CLAUDE.md)"
    cmp -s "$k" "$t/CLAUDE.md" || case_fail "--update $mode rewrote a CLAUDE.md that differs only in CRLF"
  done
  [ ! -e "$t/.harness-backup" ] || case_fail "--update backed up a CLAUDE.md that differs only in CRLF"
  printf '<!-- HARNESS:BEGIN -->\nold\n<!-- HARNESS:END -->\nown line\n' > "$t/CLAUDE.md"; cp "$t/CLAUDE.md" "$k"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --update --dry-run --yes
  expect_out "merge    CLAUDE.md (replace managed block" "--update --dry-run (old block)"
  cmp -s "$k" "$t/CLAUDE.md" || case_fail "--update --dry-run wrote CLAUDE.md"
  [ ! -e "$t/CLAUDE.md.harness-tmp" ] || case_fail "--update --dry-run left CLAUDE.md.harness-tmp"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --update --yes
  expect_out "merged   CLAUDE.md (replaced managed block" "--update (old block)"
  [ "$(tail -n 1 "$t/CLAUDE.md")" = "own line" ] || case_fail "--update lost the project line after the block"
}

# --- US-040: --update names what the project loses ---------------------------------

# A harness with two committed versions and a project that has the first one.
# Sets D (harness) and T (project). Version 1 also ships three files that
# version 2 does not.
mk_update_repos() {
  local f
  if tpl_src update; then
    new_path fx; D="$REPLY"; cp -R "${TPL_SRC%%$'\n'*}" "$D"
    f="${TPL_SRC#*$'\n'}"; new_path repo; T="$REPLY"; cp -R "${f%$'\n'}" "$T"
    return 0
  fi
  new_fixture D; new_repo T; slim_manifest "$D"
  # As in a real clone: LF in the history, also when this checkout has CRLF files.
  git -C "$D" config core.autocrlf input
  mkdir -p "$D/.claude/skills/old"
  for f in .claude/skills/old/SKILL.md docs/old.md docs/older.md; do printf 'old text\n' > "$D/$f"; done
  cp "$D/scripts/install-harness.sh" "$D/install.v2"
  sed -i 's|^docs/HARNESS.md$|&\n.claude/skills/old/SKILL.md\ndocs/old.md\ndocs/older.md|' "$D/scripts/install-harness.sh"
  git -C "$D" add -A; gcommit "$D" v1
  run bash "$D/scripts/install-harness.sh" --directory "$T" --yes
  expect_rc 0 "install-harness.sh --yes (version 1)"
  [ -f "$T/docs/older.md" ] || case_fail "the fixture did not install the version 1 files"
  mv "$D/install.v2" "$D/scripts/install-harness.sh"
  for f in docs/HARNESS.md scripts/README.md scripts/validate.sh; do printf '# v2\n' >> "$D/$f"; done
  sed -i 's/^<!-- HARNESS:END -->/v2 line\n&/' "$D/CLAUDE.md"
  git -C "$D" add -A; gcommit "$D" v2
}

case_install_update_names_local_edits() {
  local w named args
  mk_update_repos
  printf 'project rule\n' >> "$T/docs/HARNESS.md"
  to_crlf "$T/scripts/README.md"  # an older version with other line endings
  printf 'project text\n' >> "$T/CLAUDE.md"  # outside the block
  for w in "--update --dry-run" "--update"; do
    read -ra args <<< "$w"
    run bash "$D/scripts/install-harness.sh" --directory "$T" --yes "${args[@]}"
    expect_rc 0 "$w"
    expect_out "updated: 4," "$w"
    named="$(sed -n 's/^edited   //p' <<< "$OUT")"
    [ "$named" = "docs/HARNESS.md" ] || case_fail "$w: expected only docs/HARNESS.md to be named, got: $(tr '\n' ' ' <<< "$named")"
    expect_out "1 file(s) below held edits" "$w"
    [ "$(sed -n '/^Done\./,$p' <<< "$OUT" | grep -c '^edited')" = 1 ] || case_fail "$w: the names must come after the Done line"
  done
  expect_no_out "cannot tell" "--update"
  grep -qxF 'project rule' "$T"/.harness-backup/*/docs/HARNESS.md || case_fail "--update: no backup of the edited file"
  # The backup is out of git, and the project's own .gitignore is not touched.
  git -C "$T" add -A
  [ -z "$(git -C "$T" ls-files .harness-backup)" ] || case_fail "git add -A staged the backup"
  [ ! -e "$T/.gitignore" ] || case_fail "--update wrote a .gitignore into the project"
  run bash "$D/scripts/install-harness.sh" --directory "$T" --update --yes
  expect_out "updated: 0," "second --update"
  expect_no_out "edited " "second --update"
  # Text that was shipped, but at another path.
  cp "$D/scripts/validate.sh" "$T/scripts/README.md"
  run bash "$D/scripts/install-harness.sh" --directory "$T" --update --yes
  expect_out "edited   scripts/README.md" "--update (text of another file)"
}

# Without a backup nothing may be replaced.
case_install_update_backup_fails() {
  local s
  mk_update_repos
  printf 'project rule\n' >> "$T/docs/HARNESS.md"
  printf 'a file\n' > "$T/.harness-backup"
  run bash "$D/scripts/install-harness.sh" --directory "$T" --update --yes
  [ "$RC" -ne 0 ] || case_fail "--update went on without a backup"
  grep -qxF 'project rule' "$T/docs/HARNESS.md" || case_fail "--update replaced a file it could not back up"
  expect_no_out "Done." "--update (no backup possible)"
  if grep -qxF 'v2 line' "$T/CLAUDE.md"; then case_fail "--update replaced the CLAUDE.md block without a backup"; fi
  # The folder can be made, but the copy fails.
  rm "$T/.harness-backup"; s="$(mktemp -d "$WORK/stub.XXXXXX")"
  printf '#!/bin/sh\nexit 1\n' > "$s/cp"; chmod +x "$s/cp"
  run env PATH="$s:$PATH" bash "$D/scripts/install-harness.sh" --directory "$T" --update --yes
  [ "$RC" -ne 0 ] || case_fail "--update went on after a failed copy"
  if grep -qxF 'v2 line' "$T/CLAUDE.md"; then case_fail "--update replaced the CLAUDE.md block after a failed copy"; fi
}

case_install_update_names_claude_block() {
  local w
  mk_update_repos
  sed -i 's/^<!-- HARNESS:END -->/project rule in the block\n&/' "$T/CLAUDE.md"
  for w in --dry-run --yes; do
    run bash "$D/scripts/install-harness.sh" --directory "$T" --update --yes "$w"
    expect_rc 0 "--update $w (edited block)"
    expect_out "edited   CLAUDE.md (inside the managed block)" "--update $w (edited block)"
  done
  # Current, but for the dry run, which reports the block as replaced anyway.
  to_crlf "$T/CLAUDE.md"
  run bash "$D/scripts/install-harness.sh" --directory "$T" --update --yes --dry-run
  expect_no_out "edited " "--update --dry-run (current block, CRLF)"
  # The same for a source block that is not committed yet.
  sed -i 's/^v2 line/v3 line/' "$D/CLAUDE.md"
  run bash "$D/scripts/install-harness.sh" --directory "$T" --update --yes
  expect_no_out "edited " "--update (older block)"
  run bash "$D/scripts/install-harness.sh" --directory "$T" --update --yes --dry-run
  expect_no_out "edited " "--update --dry-run (current block, not committed)"
}

case_install_update_names_retired_files() {
  mk_update_repos
  printf 'mine\n' >> "$T/docs/old.md"
  printf 'mine\n' >> "$T/.claude/skills/old/SKILL.md"
  run bash "$D/scripts/install-harness.sh" --directory "$T" --update --yes
  expect_rc 0 "--update (retired files)"
  expect_out "retired  .claude/skills/old/SKILL.md (edited by the project)" "--update (retired skill, edited)"
  expect_out "retired  docs/older.md" "--update (retired file)"
  expect_no_out "docs/older.md (edited" "--update (retired file)"
  expect_no_out "docs/old.md" "--update (the project's own file now)"
  [ "$(grep -c '^retired ' <<< "$OUT")" = 2 ] || case_fail "--update: expected 2 retired files, got: $(grep '^retired ' <<< "$OUT" | tr '\n' ' ')"
  [ -f "$T/docs/older.md" ] && [ -f "$T/.claude/skills/old/SKILL.md" ] || case_fail "--update deleted a retired file"
  rm -r "$T/docs/older.md" "$T/.claude/skills/old"
  run bash "$D/scripts/install-harness.sh" --directory "$T" --update --yes
  expect_no_out "retired " "--update (retired files gone)"
}

# No history to compare with: say so, never "no edits".
case_install_update_without_history() {
  local s url w="cannot tell which of the replaced files held edits"
  mk_update_repos
  printf 'project rule\n' >> "$T/docs/HARNESS.md"
  url="$D"
  if command -v cygpath >/dev/null 2>&1; then url="/$(cygpath -m "$D")"; fi
  s="$(mktemp -d "$WORK/src.XXXXXX")"; cp "$D/scripts/install-harness.sh" "$s/"
  run env HARNESS_SOURCE_BASE_URL="file://$url" bash "$s/install-harness.sh" --directory "$T" --update --dry-run --yes
  expect_rc 0 "--update (remote source)"; expect_out "$w" "--update (remote source)"
  git clone -q --depth 1 "file://$url" "$s/shallow"
  run bash "$s/shallow/scripts/install-harness.sh" --directory "$T" --update --dry-run --yes
  expect_rc 0 "--update (shallow source)"; expect_out "$w" "--update (shallow source)"
  # A download unpacked inside some other repository.
  git init -q "$s/other"; cp -R "$s/shallow" "$s/other/sub"; rm -rf "$s/other/sub/.git"
  git -C "$s/other" add -A; gcommit "$s/other" x
  run bash "$s/other/sub/scripts/install-harness.sh" --directory "$T" --update --dry-run --yes
  expect_rc 0 "--update (download)"; expect_out "$w" "--update (download)"
  expect_no_out "edited " "--update (download)"
}

# /dev/tty can look readable and still fail to open.
case_install_without_terminal() {
  local d t drop=(env); new_fixture d; new_repo t; slim_manifest "$d"
  if (: < /dev/tty) 2>/dev/null; then
    command -v setsid >/dev/null 2>&1 || not_applicable "no setsid to drop the terminal"
    drop=(setsid -w)
  fi
  run "${drop[@]}" bash "$d/scripts/install-harness.sh" --directory "$t" --dry-run
  expect_rc 0 "--dry-run without a terminal"
  expect_out "Done. Created:" "--dry-run without a terminal"
  run "${drop[@]}" bash "$d/scripts/install-harness.sh" --directory "$t"
  expect_rc 1 "install without a terminal and --yes"
  expect_out "add --yes" "install without a terminal and --yes"
  [ ! -e "$t/docs" ] || case_fail "install without a terminal and --yes wrote files"
}

# --- US-033: portable installs ---------------------------------------------------

# Cuts the manifest of fixture $1's installer to four files, so that a case can
# run it many times.
slim_manifest() {
  awk '/^done <<.EOF.$/ { print; print "docs/HARNESS.md\nscripts/README.md\nscripts/validate.sh\nscripts/harness-check.sh\nscripts/list-packets.sh"; skip = 1; next }
       /^EOF$/ { skip = 0 }
       !skip' "$1/scripts/install-harness.sh" > "$1/install.slim"
  stdin_to "$1/scripts/install-harness.sh" < "$1/install.slim"  # as cat did, no process (US-092)
}

attrs() {  # $1 = repo, rest = paths; prints "<path>: <attribute>: <value>" lines
  local t="$1"; shift
  git -C "$t" check-attr text eol -- "$@"
}

expect_lf_block() {  # $1 = repo, $2 = what was run
  local f want text n line all files
  [ -f "$1/.gitattributes" ] || case_fail "$2: no .gitattributes"
  n=0
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in '# HARNESS:BEGIN'*) n=$((n + 1)) ;; esac
  done < "$1/.gitattributes"
  [ "$n" = 1 ] || case_fail "$2: expected one managed block in .gitattributes"
  # One check-attr for every file; each file again only to name a mismatch.
  all="" files=(.harness/quick .harness/lib/x.py .harness/README.md scripts/validate.sh scripts/harness-check.sh)
  for f in "${files[@]}"; do
    case "$f" in *.sh) text="set" ;; *) text="auto" ;; esac
    all+="${all:+$'\n'}$f: text: $text"$'\n'"$f: eol: lf"
  done
  [ "$(attrs "$1" "${files[@]}")" = "$all" ] && return 0
  for f in "${files[@]}"; do
    case "$f" in *.sh) text="set" ;; *) text="auto" ;; esac
    want="$f: text: $text"$'\n'"$f: eol: lf"
    [ "$(attrs "$1" "$f")" = "$want" ] || case_fail "$2: expected text $text and eol lf for $f, got: $(attrs "$1" "$f" | tr '\n' ' ')"
  done
  case_fail "$2: git check-attr of the five files together differs from each alone"
}

# Windows checkouts gave installed scripts CRLF, which Linux bash cannot run.
# Every mode that writes must leave the block, and the block must change no
# attribute of a path the harness does not own.
case_install_gitattributes_every_mode() {
  local d t r url before mode
  local others=(app/vendor/a.js scripts/own.sh scripts/README.md docs/HARNESS.md sub/scripts/validate.sh sub/.harness/quick quick .harness-backup/x .gitattributes)
  new_fixture d; slim_manifest "$d"
  new_repo t
  run bash "$d/scripts/install-harness.sh" --directory "$t" --yes
  expect_rc 0 "install-harness.sh --yes"
  expect_out "created  .gitattributes" "install-harness.sh --yes"
  expect_lf_block "$t" "install-harness.sh --yes"
  for mode in --merge --override --update; do
    rm "$t/.gitattributes"
    run bash "$d/scripts/install-harness.sh" --directory "$t" "$mode" --yes
    expect_rc 0 "install-harness.sh $mode"
    expect_lf_block "$t" "install-harness.sh $mode"
  done

  # The remote path, as in `curl ... | bash`: the script is read from stdin.
  rm "$t/.gitattributes"
  url="$d"
  if command -v cygpath >/dev/null 2>&1; then url="/$(cygpath -m "$d")"; fi
  r="$(mktemp -d "$WORK/remote.XXXXXX")"
  cd "$r"
  run env HARNESS_SOURCE_BASE_URL="file://$url" bash -s -- --directory "$t" --update --yes < "$d/scripts/install-harness.sh"
  expect_rc 0 "install-harness.sh --update (remote source)"
  expect_lf_block "$t" "install-harness.sh --update (remote source)"

  # --force, over rules that cover harness paths too: the block wins for those
  # and changes nothing for the others.
  new_repo t
  printf 'app/vendor/** -text\n*.sh -text\n*.md text eol=crlf\n' > "$t/.gitattributes"
  before="$(attrs "$t" "${others[@]}")"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --force --yes
  expect_rc 0 "install-harness.sh --force"
  expect_lf_block "$t" "install-harness.sh --force"
  [ "$(attrs "$t" "${others[@]}")" = "$before" ] || case_fail "the block changed attributes of a path the harness does not own: $(attrs "$t" "${others[@]}" | diff <(printf '%s\n' "$before") - | tr '\n' ' ')"
}

# An existing .gitattributes is the project's file: only the block may change.
# $w/<name>/in is the file before, $w/<name>/want the exact bytes after.
case_install_gitattributes_merge() {
  local d t w block cblock name old
  new_fixture d; slim_manifest "$d"
  w="$(mktemp -d "$WORK/attr.XXXXXX")"
  new_repo t
  run bash "$d/scripts/install-harness.sh" --directory "$t" --yes
  expect_rc 0 "install-harness.sh --yes"
  block="$w/block"; cblock="$w/cblock"
  cp "$t/.gitattributes" "$block"
  cp "$block" "$cblock"; to_crlf "$cblock"

  old='# HARNESS:BEGIN\n/old.sh text eol=lf\n# HARNESS:END\n'
  mkdir "$w/crlf" "$w/no_newline" "$w/empty" "$w/old_block" "$w/old_crlf" "$w/messy"
  printf '# mine\r\n*.png binary\r\n' > "$w/crlf/in"
  cat "$w/crlf/in" "$cblock" > "$w/crlf/want"
  printf '# mine\n*.png binary' > "$w/no_newline/in"
  { cat "$w/no_newline/in"; printf '\n'; cat "$block"; } > "$w/no_newline/want"
  : > "$w/empty/in"
  cp "$block" "$w/empty/want"
  # A refresh keeps the block's place, and a last line without a newline.
  printf 'a -text\n\n%bb -text' "$old" > "$w/old_block/in"
  { printf 'a -text\n\n'; cat "$block"; printf 'b -text'; } > "$w/old_block/want"
  printf 'a -text\n%bb -text\n' "$old" > "$w/old_crlf/in"; to_crlf "$w/old_crlf/in"
  { printf 'a -text\r\n'; cat "$cblock"; printf 'b -text\r\n'; } > "$w/old_crlf/want"
  # A marker without its partner, or inside a longer line, is content. Every
  # complete block is refreshed in place: removing one would let the unpaired
  # markers around it form a new block, and the next run would drop its lines.
  printf '# HARNESS:END\na -text\n# HARNESS:BEGIN\nb -text\n%bc -text\n# HARNESS:BEGIN\n*.png binary\n%b*.psd -text\n# HARNESS:END\n# see # HARNESS:BEGIN\ne -text\n# HARNESS:END\n# HARNESS:BEGIN\nf -text\n# HARNESS:END of it\n' "$old" "$old" > "$w/messy/in"
  { printf '# HARNESS:END\na -text\n# HARNESS:BEGIN\nb -text\n'; cat "$block"
    printf 'c -text\n# HARNESS:BEGIN\n*.png binary\n'; cat "$block"
    printf '*.psd -text\n# HARNESS:END\n# see # HARNESS:BEGIN\ne -text\n# HARNESS:END\n# HARNESS:BEGIN\nf -text\n# HARNESS:END of it\n'; } > "$w/messy/want"

  for name in crlf no_newline empty old_block old_crlf messy; do
    cp "$w/$name/in" "$t/.gitattributes"
    rm -rf "$t/.harness-backup"
    case "$name" in crlf|old_block)  # one append, one replace
      run bash "$d/scripts/install-harness.sh" --directory "$t" --update --dry-run --yes
      expect_rc 0 "--dry-run ($name)"
      expect_out "merge    .gitattributes" "--dry-run ($name)"
      cmp -s "$w/$name/in" "$t/.gitattributes" || case_fail "--dry-run changed .gitattributes ($name)"
      [ ! -e "$t/.harness-backup" ] || case_fail "--dry-run wrote a backup ($name)" ;;
    esac
    run bash "$d/scripts/install-harness.sh" --directory "$t" --update --yes
    expect_rc 0 "--update ($name)"
    cmp -s "$w/$name/want" "$t/.gitattributes" || case_fail "--update ($name): unexpected .gitattributes: $(diff "$w/$name/want" "$t/.gitattributes" | od -c | head -n 4 | tr '\n' ' ')"
    cmp -s "$w/$name/in" "$t"/.harness-backup/*/.gitattributes || case_fail "--update ($name): no backup of the previous .gitattributes"
    case "$name" in crlf|old_block|messy)
      rm -rf "$t/.harness-backup"
      run bash "$d/scripts/install-harness.sh" --directory "$t" --update --yes
      expect_out "skip     .gitattributes (managed block already current)" "second --update ($name)"
      cmp -s "$w/$name/want" "$t/.gitattributes" || case_fail "second --update changed .gitattributes ($name)"
      [ ! -e "$t/.harness-backup" ] || case_fail "second --update wrote a backup ($name)" ;;
    esac
  done
  # A file committed with LF and checked out with CRLF is still current.
  cp "$w/old_block/want" "$t/.gitattributes"; to_crlf "$t/.gitattributes"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --update --dry-run --yes
  expect_out "skip     .gitattributes (managed block already current)" "--dry-run (CRLF checkout)"
  # A stale second block is seen behind a current first one.
  { cat "$block"; printf '%b' "$old"; } > "$t/.gitattributes"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --update --dry-run --yes
  expect_out "merge    .gitattributes" "--dry-run (stale second block)"
  # A dry run on a project without the file only names it.
  rm "$t/.gitattributes"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --update --dry-run --yes
  expect_out "create   .gitattributes" "--dry-run (no .gitattributes)"
  [ ! -e "$t/.gitattributes" ] || case_fail "--dry-run created .gitattributes"
}

# Git ignores a symlinked .gitattributes, and the link may lead out of the
# project: nothing is written through it, and the user is told.
case_install_gitattributes_symlink() {
  local d t o mode args; new_fixture d; slim_manifest "$d"
  o="$(mktemp -d "$WORK/outside.XXXXXX")"
  new_repo t
  printf '*.png binary\n' > "$o/attrs"
  # winsymlinks: Git Bash would copy the file instead of linking it.
  MSYS=winsymlinks:sys ln -s "$o/attrs" "$t/.gitattributes"
  for mode in "--force --dry-run" --force --override "--update --dry-run" --update; do
    if [ "$mode" = "--update --dry-run" ]; then  # from here on, a dangling link
      mv "$t/.gitattributes" "$o/link"
      MSYS=winsymlinks:sys ln -s "$o/missing" "$t/.gitattributes"
    fi
    [ -L "$t/.gitattributes" ] || case_fail "no symlink was made, so the case proves nothing ($mode)"
    read -r -a args <<< "$mode"
    run bash "$d/scripts/install-harness.sh" --directory "$t" --yes "${args[@]}"
    expect_rc 0 "install-harness.sh $mode (symlinked .gitattributes)"
    expect_out "Warning: .gitattributes is a symbolic link" "install-harness.sh $mode (symlinked .gitattributes)"
    expect_out "rules were not installed" "install-harness.sh $mode (symlinked .gitattributes)"
    expect_out "Done. Created:" "install-harness.sh $mode (symlinked .gitattributes)"
    [ -L "$t/.gitattributes" ] || case_fail "install-harness.sh $mode replaced the link"
    [ "$(cat "$o/attrs")" = "*.png binary" ] || case_fail "install-harness.sh $mode wrote through the link"
    [ ! -e "$o/missing" ] || case_fail "install-harness.sh $mode created the target of a dangling link"
  done
  [ -f "$t/scripts/validate.sh" ] || case_fail "the rest of the install did not complete"
}

# With the full manifest: the block names every shipped script and no other
# one, and this repository carries the same block.
case_install_gitattributes_manifest() {
  local d t shipped pinned; new_fixture d; new_repo t
  run bash "$d/scripts/install-harness.sh" --directory "$t" --yes
  expect_rc 0 "install-harness.sh --yes"
  shipped="$(cd "$t" && find . -type f -name '*.sh' | sed 's/^\.//' | LC_ALL=C sort)"
  pinned="$(awk '$1 ~ /\.sh$/ && $2 == "text" && $3 == "eol=lf" { print $1 }' "$t/.gitattributes" | LC_ALL=C sort)"
  [ -n "$shipped" ] && [ "$shipped" = "$pinned" ] || case_fail "shipped scripts and .gitattributes differ: $(diff <(printf '%s\n' "$shipped") <(printf '%s\n' "$pinned") | tr '\n' ' ')"
  cmp -s "$t/.gitattributes" <(awk '{ sub(/\r$/, "") } /^# HARNESS:BEGIN$/ { f = 1 } f { print } /^# HARNESS:END$/ { f = 0 }' "$d/.gitattributes") \
    || case_fail "the managed block in this repository's .gitattributes is not the one the installer writes — run: bash scripts/install-harness.sh --directory . --merge --yes"
}

# The whole defect: commit an install the way Windows does (autocrlf, no file
# modes), clone it the same way, and run it.
case_install_survives_windows_commit() {
  local d t c f; new_fixture d; new_repo t
  git -C "$t" config core.autocrlf true
  # A compiled hook: its bytes must not change, also when the project pins it.
  printf '.harness/platform binary\n' > "$t/.gitattributes"
  git -C "$t" config core.fileMode false
  run bash "$d/scripts/install-harness.sh" --directory "$t" --yes
  expect_rc 0 "install-harness.sh --yes"
  printf '#!/usr/bin/env bash\nset -euo pipefail\necho "ok: hook ran"\n' > "$t/.harness/quick"
  chmod +x "$t/.harness/quick"
  printf 'MZ\0\1\r\nbinary\r\n\0\n' | tee "$t/.harness/platform" > "$t/.harness/release"
  git -C "$t" add -A
  git -C "$t" update-index --chmod=+x .harness/quick .harness/platform .harness/release
  gcommit "$t" "install"
  c="$(mktemp -d "$WORK/clone.XXXXXX")"
  git clone -q -c core.autocrlf=true "$t" "$c"
  if cmp -s "$c/docs/HARNESS.md" <(tr -d '\r' < "$c/docs/HARNESS.md"); then
    case_fail "the clone has no CRLF at all, so it proves nothing"
  fi
  for f in platform release; do
    cmp -s "$t/.harness/$f" "$c/.harness/$f" || case_fail "the binary hook .harness/$f changed between commit and clone"
  done
  for f in "$c"/scripts/*.sh "$c"/.harness/*.example "$c"/.harness/README.md "$c"/.harness/quick; do
    cmp -s "$f" <(tr -d '\r' < "$f") || case_fail "${f#"$c"/} has CRLF in an autocrlf clone"
  done
  run bash "$c/scripts/validate.sh" quick
  expect_rc 0 "validate.sh quick in the clone"
  expect_out "ok: hook ran" "validate.sh quick in the clone"
}

# A hook committed from Windows has no exec bit in git; the gate passed there
# and stopped in a Linux clone.
case_harness_check_hook_exec_bit() {
  local d r oid rungs=(quick integration e2e platform release); new_fixture d
  git -C "$d" config core.fileMode false
  rm "$d/scripts/install-harness.sh"  # as in a consumer; the run is faster without its manifest checks
  for r in "${rungs[@]}"; do printf '#!/bin/sh\necho ok\n' > "$d/.harness/$r"; chmod +x "$d/.harness/$r"; done
  git -C "$d" add .harness/README.md .harness/*.example
  git -C "$d" update-index --chmod=-x .harness/quick.example
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (untracked hooks; tracked examples without the exec bit)"
  for r in "${rungs[@]}"; do git -C "$d" add ".harness/$r"; git -C "$d" update-index --chmod=-x ".harness/$r"; done
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (tracked hooks without the exec bit)"
  expect_out "FAILED with 5 violation(s)" "harness-check (tracked hooks without the exec bit)"
  for r in "${rungs[@]}"; do
    expect_out ".harness/$r: tracked by git without the exec bit" "harness-check (tracked hooks without the exec bit)"
    expect_out "git update-index --chmod=+x .harness/$r" "harness-check (tracked hooks without the exec bit)"
    git -C "$d" update-index --chmod=+x ".harness/$r"
  done
  # A symlink has no exec bit of its own.
  oid="$(printf 'quick' | git -C "$d" hash-object -w --stdin)"
  git -C "$d" update-index --cacheinfo "120000,$oid,.harness/e2e"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (tracked hooks with the exec bit; one is a symlink)"
  # An index that git cannot read is reported, not passed in silence.
  printf 'broken' > "$d/.git/index"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (unreadable git index)"
  expect_out "warn: git could not list the .harness/ hooks" "harness-check (unreadable git index)"
  rm -rf "$d/.git"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (not a git repo)"
  expect_no_out "git could not list" "harness-check (not a git repo)"
}

# US-049: a symlinked hook passed whatever the mode of the file it points to,
# and a Linux checkout could not run it.
case_harness_check_hook_symlink() {
  local d w n; new_fixture d
  git -C "$d" config core.fileMode false
  rm "$d/scripts/install-harness.sh"
  # A symlink in the index only, so that Windows can make it too.
  link() {  # $1 = path, $2 = target
    local oid; oid="$(printf '%s' "$2" | git -C "$d" hash-object -w --stdin)"
    git -C "$d" update-index --add --cacheinfo "120000,$oid,$1"
  }
  mkdir -p "$d/tools"
  printf '#!/bin/sh\necho ok\n' > "$d/tools/check.sh"
  git -C "$d" add tools/check.sh
  git -C "$d" update-index --chmod=-x tools/check.sh
  link .harness/quick ../tools/check.sh
  link .harness/e2e quick  # a link to a link
  w="harness-check (hooks link to a file without the exec bit)"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "$w"
  expect_out "FAILED with 2 violation(s)" "$w"
  expect_out ".harness/quick: a symlink to 'tools/check.sh', which git tracks without the exec bit" "$w"
  expect_out ".harness/e2e: a symlink to 'tools/check.sh', which git tracks without the exec bit" "$w"
  expect_out "git update-index --chmod=+x tools/check.sh" "$w"
  git -C "$d" update-index --chmod=+x tools/check.sh
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (hooks link to a file with the exec bit)"
  expect_no_out "exec bit was not checked" "harness-check (hooks link to a file with the exec bit)"
  # A link git cannot follow to a tracked file is reported, not passed in silence.
  printf 'x\n' > "$d/tools/untracked.sh"
  link .harness/quick ../tools/untracked.sh
  link .harness/e2e ../tools           # a folder
  link .harness/integration ../../out  # outside the repository
  link .harness/platform platform      # itself
  w="harness-check (links git cannot follow)"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "$w"
  for n in quick e2e integration platform; do
    expect_out "warn: .harness/$n: a symlink git cannot follow to a tracked file" "$w"
  done
  n="$(grep -c 'so its exec bit was not checked' <<< "$OUT" || true)"
  [ "$n" -eq 4 ] || case_fail "$w: expected 4 warnings, got $n"
}

# US-049: a pre-commit hook of a linked worktree exports GIT_DIR, git then took
# the harness subfolder for the top of the worktree, found no hooks and passed.
case_harness_check_hook_precommit() {
  local r w t; new_repo r; w="$r-wt"
  git -C "$r" config core.fileMode false
  mkdir -p "$r/app"
  cp -R "$BASE/." "$r/app/"
  # $BASE is the fixture template, so it holds the empty repo's .git.
  rm -r "$r/app/.git" "$r/app/scripts/install-harness.sh"
  printf '#!/bin/sh\necho ok\n' > "$r/app/.harness/quick"
  printf 'v1\n' > "$r/notes"
  git -C "$r" add -A
  git -C "$r" update-index --chmod=+x app/.harness/quick
  gcommit "$r" base
  git -C "$r" worktree add -q "$w" -b wt
  printf '#!/bin/sh\nexec bash app/scripts/harness-check.sh\n' > "$r/.git/hooks/pre-commit"
  chmod +x "$r/.git/hooks/pre-commit"
  # The worktree's index has no exec bit. A partial commit of another file has
  # its own index, with the bit of HEAD, and the check reads that one.
  git -C "$w" update-index --chmod=-x app/.harness/quick
  printf 'v2\n' > "$w/notes"
  t="git commit -- notes (the commit's index has the bit)"
  run gcommit "$w" partial -- notes
  expect_rc 0 "$t"
  expect_out "harness-check passed" "$t"
  t="git commit (the hook loses its bit)"
  run gcommit "$w" mode
  expect_rc 1 "$t"
  expect_out ".harness/quick: tracked by git without the exec bit" "$t"
}

case_validate_hook_not_executable() {
  local d; new_fixture d
  # No shebang: Git Bash derives the exec bit from it and ignores chmod.
  printf 'echo ok\n' > "$d/.harness/integration"
  chmod -x "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 2 "validate.sh integration (hook not executable)"
  expect_out "hook '.harness/integration' exists but is not executable" "validate.sh integration (hook not executable)"
  expect_out "chmod +x .harness/integration" "validate.sh integration (hook not executable)"
  expect_out "git update-index --chmod=+x .harness/integration" "validate.sh integration (hook not executable)"
}

# US-039: a story record error stopped quick before the project's own checks ran.
case_validate_quick_reports_both() {
  local d w; new_fixture d
  printf '# x\n' > "$d/docs/stories/US-903-bad.md"
  w="validate.sh quick (record error, hook passes)"
  printf '#!/bin/sh\necho "ok: app checks ran"\n' > "$d/.harness/quick"
  chmod +x "$d/.harness/quick"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 1 "$w"
  expect_out "ok: app checks ran" "$w"
  expect_no_out "validate:quick passed" "$w"
  expect_out "Error: harness-check failed" "$w"
  expect_out ".harness/quick exited 0" "$w"
  expect_no_out "Error: rung 'quick' failed" "$w"
  # After the hook's output, for a reader who only sees the end.
  grep -q "US-903-bad.md: missing '## Status'" <<< "${OUT##*ok: app checks ran}" \
    || case_fail "$w: the violation is not repeated after the hook's output"

  w="validate.sh quick (record error, hook fails)"
  printf '#!/bin/sh\necho "app test broke"\nexit 4\n' > "$d/.harness/quick"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 1 "$w"
  expect_out "app test broke" "$w"
  expect_out "Error: harness-check failed" "$w"
  expect_out "Error: rung 'quick' failed (hook exit 4)" "$w"
  expect_no_out ".harness/quick exited 0" "$w"

  w="validate.sh quick (record error, hook not executable)"
  printf 'echo ok\n' > "$d/.harness/quick"
  chmod -x "$d/.harness/quick"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 1 "$w"
  expect_out "exists but is not executable" "$w"
  expect_out "Error: harness-check failed" "$w"

  w="validate.sh quick (record error, no hook)"
  rm "$d/.harness/quick"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 1 "$w"
  expect_out "Error: harness-check failed" "$w"
  expect_no_out ".harness/quick exited 0" "$w"
  expect_no_out "validate:quick passed" "$w"
}

# The hook alone fails; and the messages of validate.sh no case triggered.
case_validate_quick_hook_fails_and_usage() {
  local d; new_fixture d
  printf '#!/bin/sh\necho "app test broke"\nexit 4\n' > "$d/.harness/quick"
  chmod +x "$d/.harness/quick"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 1 "validate.sh quick (hook fails)"
  expect_out "Error: rung 'quick' failed (hook exit 4)" "validate.sh quick (hook fails)"
  expect_no_out "Error: harness-check failed" "validate.sh quick (hook fails)"
  expect_no_out "validate:quick passed" "validate.sh quick (hook fails)"
  run bash "$d/scripts/validate.sh"
  expect_rc 2 "validate.sh (no rung)"
  expect_out "usage: validate.sh <quick|integration|e2e|platform|release>" "validate.sh (no rung)"
  run bash "$d/scripts/validate.sh" quik
  expect_rc 2 "validate.sh quik"
  expect_out "unknown rung 'quik'" "validate.sh quik"
  rm -f "$d/.harness/e2e"
  run bash "$d/scripts/validate.sh" e2e
  expect_rc 2 "validate.sh e2e (no hook)"
  expect_out "rung 'e2e' is not configured" "validate.sh e2e (no hook)"
}

# Exit 1 = found problems, 2 = could not run; a finding wins over "could not run".
case_validate_could_not_run_exit_code() {
  local d w; new_fixture d
  w="validate.sh integration (hook exits 2)"
  printf '#!/bin/sh\necho "cannot reach the test database"\nexit 2\n' > "$d/.harness/integration"
  chmod +x "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 2 "$w"
  expect_out "Error: rung 'integration' could not run (hook exit 2)" "$w"
  w="validate.sh integration (hook exits 127)"
  printf '#!/bin/sh\nexit 127\n' > "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 2 "$w"
  expect_out "could not run (hook exit 127)" "$w"
  expect_no_out "is not configured" "$w"
  w="validate.sh integration (hook exits 1)"
  printf '#!/bin/sh\necho "2 tests failed"\nexit 1\n' > "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 1 "$w"
  expect_out "Error: rung 'integration' failed (hook exit 1)" "$w"
  w="validate.sh quick (hook exits 2)"
  printf '#!/bin/sh\necho "cannot read .eslintrc"\nexit 2\n' > "$d/.harness/quick"
  chmod +x "$d/.harness/quick"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 2 "$w"
  expect_out "Error: rung 'quick' could not run (hook exit 2)" "$w"
  expect_no_out "Error: harness-check" "$w"
  w="validate.sh quick (record error, hook exits 2)"
  printf '# x\n' > "$d/docs/stories/US-903-bad.md"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 1 "$w"
  expect_out "Error: harness-check failed" "$w"
  expect_out "could not run (hook exit 2)" "$w"
  w="validate.sh quick (harness-check cannot run)"
  rm "$d/docs/stories/US-903-bad.md" "$d/.harness/quick"
  printf 'echo "cannot enter the repo root" >&2\nexit 2\n' > "$d/scripts/harness-check.sh"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 2 "$w"
  expect_out "Error: harness-check could not run (exit 2)" "$w"
  expect_no_out "validate:quick passed" "$w"
}

# US-074: an unedited .harness/<rung>.example installed as the hook is "not
# configured", so the rung could not run (exit 2), the same as an absent hook.
case_validate_unedited_examples() {
  local d r w; new_fixture d
  for r in quick integration e2e platform release; do
    w="validate.sh $r (unedited $r.example as the hook)"
    cp "$d/.harness/$r.example" "$d/.harness/$r"
    chmod +x "$d/.harness/$r"
    run bash "$d/scripts/validate.sh" "$r"
    expect_rc 2 "$w"
    expect_out "Error: rung '$r' could not run (hook exit 2)" "$w"
    expect_out "not configured" "$w"
  done
}

# US-074: every example shows how to map a wrapped tool's exit 2 on findings
# (GNU make) to 1, and that line, run as a hook, makes the rung a finding.
case_validate_hook_maps_tool_exit2() {
  local d r line w; new_fixture d
  for r in quick integration e2e platform release; do
    line="$(grep -m1 'make check ||' "$d/.harness/$r.example" || true)"
    [ -n "$line" ] || case_fail ".harness/$r.example: no line shows how to map a tool's exit 2 to 1"
  done
  line="${line#\#}"
  line="${line#"${line%%[![:space:]]*}"}"
  line="${line/make check/(exit 2)}"
  w="validate.sh integration (hook maps its tool's exit 2 to 1)"
  printf '#!/usr/bin/env bash\n%s\n' "$line" > "$d/.harness/integration"
  chmod +x "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 1 "$w"
  expect_out "Error: rung 'integration' failed (hook exit 1)" "$w"
}

# --- AC8: scripts/secret-scan.sh --------------------------------------------------

SECRET_PATHS=(.env .env.local .envrc .env_local app.env config/.env.prod id_rsa id_rsa.pub server.key cert.pem a.p12 ca.crt x.secret secrets/token deploy/secrets/a.txt)
CLEAN_PATHS=(README.md environment.md docs/envelope.md keys.md)
# The push regex before US-013 (harness-git-push step 4). The new pattern must
# match every path this one matched.
OLD_PUSH_RE='(\.env([./]|$)|id_rsa|\.(key|pem|p12|crt|secret)$|(^|/)secrets/)'

add_files() {  # $1 = repo, rest = paths to create and stage
  local r="$1" p; shift
  for p in "$@"; do
    case "$p" in */*) [ -d "$r/${p%/*}" ] || mkdir -p "$r/${p%/*}" ;; esac
    printf 'x\n' > "$r/$p"
  done
  git -C "$r" add -- "$@"
}

case_secret_scan_staged() {
  local r p n; new_repo r
  add_files "$r" "${SECRET_PATHS[@]}" "${CLEAN_PATHS[@]}"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 1 "secret-scan.sh --staged (secret and clean paths)"
  for p in "${SECRET_PATHS[@]}"; do expect_out "FAIL: $p matches" "secret-scan.sh --staged ($p)"; done
  for p in "${CLEAN_PATHS[@]}"; do expect_no_out "FAIL: $p " "secret-scan.sh --staged ($p)"; done
  expect_out "git restore --staged" "secret-scan.sh --staged (fix message)"
  n="$(printf '%s\n' "$OUT" | grep -c '^FAIL: ' || true)"
  [ "$n" -eq 15 ] || case_fail "secret-scan.sh --staged: expected 15 FAIL lines, got $n"
  new_repo r
  add_files "$r" "${CLEAN_PATHS[@]}"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 0 "secret-scan.sh --staged (clean paths only)"
  expect_out "ok: secret-scan: 4 path(s) checked" "secret-scan.sh --staged (clean paths only)"
}

case_secret_scan_superset_of_old_regex() {
  local r p; new_repo r
  add_files "$r" "${SECRET_PATHS[@]}" "${CLEAN_PATHS[@]}"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  for p in "${SECRET_PATHS[@]}" "${CLEAN_PATHS[@]}"; do
    if grep -qE "$OLD_PUSH_RE" <<< "$p"; then
      expect_out "FAIL: $p matches" "secret-scan.sh --staged ($p, matched by the old push regex)"
    fi
  done
}

case_secret_scan_range() {
  local r c1 c2; new_repo r
  add_files "$r" README.md; gcommit "$r" "c1"; c1="$(git -C "$r" rev-parse HEAD)"
  add_files "$r" .env; gcommit "$r" "c2"; c2="$(git -C "$r" rev-parse HEAD)"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' '$c1..HEAD'"
  expect_rc 1 "secret-scan.sh c1..HEAD (adds .env)"
  expect_out "FAIL: .env matches" "secret-scan.sh c1..HEAD (adds .env)"
  add_files "$r" docs/a.md; gcommit "$r" "c3"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' '$c2..HEAD'"
  expect_rc 0 "secret-scan.sh c2..HEAD (clean)"
}

# D4: a secret added then deleted inside the range is still pushed in history,
# and a merge commit can add a file that none of its parents has.
case_secret_scan_range_history() {
  local r base main; new_repo r
  add_files "$r" README.md; gcommit "$r" "c1"; base="$(git -C "$r" rev-parse HEAD)"
  add_files "$r" .env; gcommit "$r" "add"
  git -C "$r" rm -q .env; gcommit "$r" "rm"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' '$base..HEAD'"
  expect_rc 1 "secret-scan.sh base..HEAD (.env added, then deleted)"
  expect_out "FAIL: .env matches" "secret-scan.sh base..HEAD (.env added, then deleted)"
  base="$(git -C "$r" rev-parse HEAD)"
  main="$(git -C "$r" symbolic-ref --short HEAD)"
  git -C "$r" checkout -q -b side
  add_files "$r" docs/side.md; gcommit "$r" "side"
  git -C "$r" checkout -q "$main"
  git -C "$r" -c user.name=tests -c user.email=tests@example.invalid merge -q --no-ff --no-commit side
  add_files "$r" deploy/prod.pem
  gcommit "$r" "merge"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' '$base..HEAD'"
  expect_rc 1 "secret-scan.sh base..HEAD (merge commit adds deploy/prod.pem)"
  expect_out "FAIL: deploy/prod.pem matches" "secret-scan.sh base..HEAD (merge commit adds deploy/prod.pem)"
}

# D5: a user's git config must not narrow what the scan reads.
case_secret_scan_hostile_config() {
  local r base main; new_repo r
  git -C "$r" config log.showRoot false
  git -C "$r" config log.diffMerges off
  git -C "$r" config diff.relative true
  add_files "$r" README.md; gcommit "$r" "c1"; base="$(git -C "$r" rev-parse HEAD)"
  main="$(git -C "$r" symbolic-ref --short HEAD)"
  git -C "$r" checkout -q --orphan other
  git -C "$r" rm -q -r --cached .
  rm -f "$r/README.md"
  add_files "$r" .env; gcommit "$r" "unrelated root adds .env"
  git -C "$r" checkout -q -f "$main"
  git -C "$r" -c user.name=tests -c user.email=tests@example.invalid merge -q -s ours --allow-unrelated-histories -m "merge other" other
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' '$base..HEAD'"
  expect_rc 1 "secret-scan.sh base..HEAD (root commit adds .env, log.showRoot=false)"
  expect_out "FAIL: .env matches" "secret-scan.sh base..HEAD (root commit adds .env, log.showRoot=false)"
  base="$(git -C "$r" rev-parse HEAD)"
  git -C "$r" checkout -q -b side
  add_files "$r" docs/side.md; gcommit "$r" "side"
  git -C "$r" checkout -q "$main"
  git -C "$r" -c user.name=tests -c user.email=tests@example.invalid merge -q --no-ff --no-commit side
  add_files "$r" deploy/prod.pem
  gcommit "$r" "merge"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' '$base..HEAD'"
  expect_rc 1 "secret-scan.sh base..HEAD (merge adds deploy/prod.pem, log.diffMerges=off)"
  expect_out "FAIL: deploy/prod.pem matches" "secret-scan.sh base..HEAD (merge adds deploy/prod.pem, log.diffMerges=off)"
  mkdir -p "$r/sub"
  add_files "$r" a.pem
  run bash -c "cd '$r/sub' && bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 1 "secret-scan.sh --staged from sub/ (a.pem at the root, diff.relative=true)"
  expect_out "FAIL: a.pem matches" "secret-scan.sh --staged from sub/ (a.pem at the root, diff.relative=true)"
}

# D4: removing a secret file from the index is the fix, not a hit.
case_secret_scan_staged_deletion() {
  local r; new_repo r
  add_files "$r" README.md .env; gcommit "$r" "c1"
  git -C "$r" rm -q --cached .env
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 0 "secret-scan.sh --staged (git rm --cached .env)"
}

# D4: names git would C-quote (", \, tab, newline) are still matched.
case_secret_scan_quoted_paths() {
  local r blob p n; new_repo r
  git -C "$r" config core.protectNTFS false
  blob="$(printf 'x\n' | git -C "$r" hash-object -w --stdin)"
  for p in 'my"dir/server.key' $'tab\tdir/prod.pem' 'back\slash.p12' $'nl\nx.pem'; do
    git -C "$r" update-index --add --cacheinfo "100644,$blob,$p"
  done
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 1 "secret-scan.sh --staged (quoted names)"
  n="$(printf '%s\n' "$OUT" | grep -c 'matches a secret-file pattern' || true)"
  [ "$n" -eq 4 ] || case_fail "secret-scan.sh --staged (quoted names): expected 4 matches, got $n"
}

# US-015: case variants of secret names are hits in both modes; FAIL names the
# path as git lists it. Each list sits in its own repo, so a case-insensitive
# file system never holds two names that differ only by case.
MIXED_SECRET_PATHS=(.ENV .Env.Local .ENVRC APP.ENV Config/.ENV.prod ID_RSA Id_Rsa.pub SERVER.KEY Cert.PEM A.P12 CA.CRT X.Secret Secrets/token Deploy/SECRETS/a.txt)
MIXED_CLEAN_PATHS=(README.MD KEYS.md ENVIRONMENT.md Docs/Envelope.md)

case_secret_scan_mixed_case() {
  local r p n base blob; new_repo r
  add_files "$r" "${MIXED_SECRET_PATHS[@]}" "${MIXED_CLEAN_PATHS[@]}"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 1 "secret-scan.sh --staged (mixed-case secret and clean paths)"
  for p in "${MIXED_SECRET_PATHS[@]}"; do expect_out "FAIL: $p matches" "secret-scan.sh --staged ($p)"; done
  for p in "${MIXED_CLEAN_PATHS[@]}"; do expect_no_out "FAIL: $p " "secret-scan.sh --staged ($p)"; done
  n="$(printf '%s\n' "$OUT" | grep -c '^FAIL: ' || true)"
  [ "$n" -eq 14 ] || case_fail "secret-scan.sh --staged (mixed case): expected 14 FAIL lines, got $n"
  new_repo r
  add_files "$r" "${MIXED_CLEAN_PATHS[@]}"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 0 "secret-scan.sh --staged (mixed-case clean paths only)"
  gcommit "$r" "c1"; base="$(git -C "$r" rev-parse HEAD)"
  add_files "$r" X.PEM; gcommit "$r" "c2"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' '$base..HEAD'"
  expect_rc 1 "secret-scan.sh base..HEAD (adds X.PEM)"
  expect_out "FAIL: X.PEM matches" "secret-scan.sh base..HEAD (adds X.PEM)"
  # The fold is ASCII-only in every locale: a Turkish locale must not turn I
  # into dotless i, and a UTF-8 locale must not fold U+0130 (I with dot) to i.
  new_repo r
  add_files "$r" ID_RSA
  run bash -c "cd '$r' && LC_ALL=tr_TR.UTF-8 bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 1 "secret-scan.sh --staged (ID_RSA, LC_ALL=tr_TR.UTF-8)"
  expect_out "FAIL: ID_RSA matches" "secret-scan.sh --staged (ID_RSA, LC_ALL=tr_TR.UTF-8)"
  new_repo r
  blob="$(printf 'x\n' | git -C "$r" hash-object -w --stdin)"
  git -C "$r" update-index --add --cacheinfo "100644,$blob,"$'\xc4\xb0'"D_RSA"
  run bash -c "cd '$r' && LC_ALL=C.UTF-8 bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 0 "secret-scan.sh --staged (U+0130 D_RSA, LC_ALL=C.UTF-8)"
}

case_secret_scan_fail_closed() {
  local r a; new_repo r
  add_files "$r" README.md; gcommit "$r" "c1"
  for a in "..HEAD" "HEAD..HEAD" "nope..HEAD" "HEAD"; do
    run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' '$a'"
    expect_rc 2 "secret-scan.sh '$a'"
    expect_out "Error: " "secret-scan.sh '$a'"
  done
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' 'nope..HEAD'"
  expect_out "does not resolve" "secret-scan.sh 'nope..HEAD'"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh'"
  expect_rc 2 "secret-scan.sh (no argument)"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 2 "secret-scan.sh --staged (nothing staged)"
  expect_out "nothing is staged" "secret-scan.sh --staged (nothing staged)"
}

# --- AC9: scripts/commit-lint.sh --------------------------------------------------

lint() {  # $1 = message text; runs commit-lint on it, outside any git repository
  local f; new_path msg; f="$REPLY"
  printf '%s' "$1" > "$f"
  # The suite may run on a story branch, whose scope rule these cases do not
  # test; each case runs in its own process, so the cd stays in it.
  cd "$WORK" || return
  run bash "$BASE/scripts/commit-lint.sh" --message-file "$f"
}

case_commit_lint_valid() {
  local f
  lint $'feat(US-013): add secret scan\n\nWhy: one pattern list.\n\n🤖\n'
  expect_rc 0 "commit-lint (valid, with 🤖)"
  lint $'docs: tidy\n\nWhy: clearer.\n'
  expect_rc 0 "commit-lint (valid, no 🤖, no scope)"
  f="$(mktemp "$WORK/msg.XXXXXX")"
  # A 72-character subject: a CR left on it would make it 73.
  printf 'fix(x): %s\r\n\r\nWhy: z.\r\n' "$(printf 'a%.0s' $(seq 64))" > "$f"
  run bash "$BASE/scripts/commit-lint.sh" --message-file "$f"
  expect_rc 0 "commit-lint (valid, CRLF, 72-character subject)"
}

case_commit_lint_type() {
  lint $'update(x): y\n\nWhy: z.\n'
  expect_rc 1 "commit-lint (type 'update')"
  expect_out "feat, fix, docs, refactor, test, chore" "commit-lint (type 'update')"
  lint $'Merge branch x\n\nWhy: z.\n'
  expect_rc 1 "commit-lint (non-conventional merge subject)"
}

case_commit_lint_length() {
  local s72
  # 'docs: ' (6) + 66 characters, 20 of them two-byte: 72 characters, 92 bytes.
  s72="docs: $(printf 'é%.0s' $(seq 20))$(printf 'a%.0s' $(seq 46))"
  lint "$s72"$'\n\nWhy: z.\n'
  expect_rc 0 "commit-lint (72-character subject with multi-byte characters)"
  lint "docs: $(printf 'a%.0s' $(seq 67))"$'\n\nWhy: z.\n'
  expect_rc 1 "commit-lint (73-character subject)"
  expect_out "73 characters, over 72" "commit-lint (73-character subject)"
}

case_commit_lint_why() {
  lint $'feat(x): y\n\nBecause reasons.\n'
  expect_rc 1 "commit-lint (no Why: line)"
  expect_out "add a body line 'Why:" "commit-lint (no Why: line)"
}

case_commit_lint_usage() {
  run bash "$BASE/scripts/commit-lint.sh" --message-file "$WORK/does-not-exist"
  expect_rc 2 "commit-lint (missing file)"
  lint $'\n  \n'
  expect_rc 2 "commit-lint (empty message)"
  run bash "$BASE/scripts/commit-lint.sh"
  expect_rc 2 "commit-lint (no arguments)"
}

# lint_on <branch> <message>: runs commit-lint on <message> in a fresh repo whose
# HEAD is <branch> (unborn: no commit is needed to read it).
lint_on() {
  local r f; new_repo r; new_path msg; f="$REPLY"
  git -C "$r" symbolic-ref HEAD "refs/heads/$1"
  printf '%s' "$2" > "$f"
  cd "$r" || return
  run bash "$BASE/scripts/commit-lint.sh" --message-file "$f"
}

case_commit_lint_story_scope() {
  local m
  lint_on story/US-901-demo $'docs: tidy\n\nWhy: z.\n'
  expect_rc 1 "commit-lint (story branch, no scope)"
  expect_out "subject scope does not name story US-901 of branch 'story/US-901-demo'" "commit-lint (story branch, no scope)"
  lint_on story/US-901-demo $'feat(US-902): y\n\nWhy: z.\n'
  expect_rc 1 "commit-lint (story branch, other story)"
  expect_out "does not name story US-901" "commit-lint (story branch, other story)"
  # A longer ID that starts with the branch's is another story.
  lint_on story/US-901-demo $'feat(US-9010): y\n\nWhy: z.\n'
  expect_rc 1 "commit-lint (story branch, longer ID)"
  # The branch's ID ends where its shape ends, as deviation-scan reads it.
  lint_on story/US-901x-demo $'docs: tidy\n\nWhy: z.\n'
  expect_rc 1 "commit-lint (branch story/US-901x-demo, no scope)"
  expect_out "does not name story US-901 of branch 'story/US-901x-demo'" "commit-lint (branch story/US-901x-demo, no scope)"
  for m in 'feat(US-901): y' 'fix(US-900,US-901): y' 'docs(US-900, US-901): y' $'docs(US-900,\tUS-901 ): y' 'test(us-901): y' 'feat(US-901)!: y'; do
    lint_on story/US-901-demo "$m"$'\n\nWhy: z.\n'
    expect_rc 0 "commit-lint (story branch, '$m')"
  done
  # An epic story: only <epic>-<ID> names it (a bare ID may match a packet in
  # another epic, and deviation-scan then reads none); another epic fails.
  lint_on story/E07-US-901-demo $'feat(e07-us-901): y\n\nWhy: z.\n'
  expect_rc 0 "commit-lint (epic branch, epic scope)"
  lint_on story/E07-US-901-demo $'feat(US-901): y\n\nWhy: z.\n'
  expect_rc 1 "commit-lint (epic branch, bare ID scope)"
  expect_out "does not name story E07-US-901 of branch 'story/E07-US-901-demo' — write the subject as 'type(E07-US-901): summary'" "commit-lint (epic branch, bare ID scope)"
  lint_on story/E07-US-901-demo $'feat(E08-US-901): y\n\nWhy: z.\n'
  expect_rc 1 "commit-lint (epic branch, other epic)"
  # Tracker keys, and E12-34, which is an ID with no epic.
  lint_on story/MY_PROJ-12-demo $'feat(MY_PROJ-12): y\n\nWhy: z.\n'
  expect_rc 0 "commit-lint (tracker-key branch)"
  lint_on story/E12-34-demo $'feat(E12-34): y\n\nWhy: z.\n'
  expect_rc 0 "commit-lint (branch E12-34)"
  lint_on story/E12-34-demo $'feat(E12-35): y\n\nWhy: z.\n'
  expect_rc 1 "commit-lint (branch E12-34, other ID)"
}

case_commit_lint_story_scope_off_branch() {
  local r f
  lint_on main $'docs: tidy\n\nWhy: z.\n'
  expect_rc 0 "commit-lint (main, no scope)"
  lint_on story/notes $'docs: tidy\n\nWhy: z.\n'
  expect_rc 0 "commit-lint (story/ branch with no ID)"
  lint_on feature/US-901-demo $'docs: tidy\n\nWhy: z.\n'
  expect_rc 0 "commit-lint (non-story branch naming an ID)"
  # Detached HEAD (a rebase, a bisect): no branch, so no story.
  new_repo r; new_path msg; f="$REPLY"
  gcommit "$r" one --allow-empty
  git -C "$r" checkout -q --detach
  printf 'docs: tidy\n\nWhy: z.\n' > "$f"
  cd "$r" || return
  run bash "$BASE/scripts/commit-lint.sh" --message-file "$f"
  expect_rc 0 "commit-lint (detached HEAD)"
  # No git on PATH, in a story branch's repository: the rule does not apply.
  # PATH holds only the other tools the script runs.
  lint_on story/US-901-demo $'docs: tidy\n\nWhy: z.\n'
  new_path nogit; mkdir -p "$REPLY"
  for c in tr grep wc tail; do
    printf '#!/bin/sh\nexec %s "$@"\n' "$(command -v "$c")" > "$REPLY/$c"
    chmod +x "$REPLY/$c"
  done
  run env PATH="$REPLY" "$BASH" "$BASE/scripts/commit-lint.sh" --message-file "$f"
  expect_rc 0 "commit-lint (no git on PATH, story branch repository)"
  expect_out "ok: commit-lint: message passes." "commit-lint (no git on PATH, story branch repository)"
}

# A breaking-change '!' after the type or the scope, as deviation-scan reads it.
case_commit_lint_breaking_marker() {
  lint $'feat(x)!: y\n\nWhy: z.\n'
  expect_rc 0 "commit-lint (breaking marker after the scope)"
  lint $'feat!: y\n\nWhy: z.\n'
  expect_rc 0 "commit-lint (breaking marker, no scope)"
  lint $'feat(x)!!: y\n\nWhy: z.\n'
  expect_rc 1 "commit-lint (two breaking markers)"
}

# On an epic branch a bare-ID scope slips deviation-scan Check 3 when another
# epic holds the same ID; commit-lint refuses it on the same fixture.
case_commit_lint_epic_scope_scan() {
  local d s m w="deviation-scan (bare ID on an epic branch)"
  d="$(mk_scan_repo)"; s="$d/docs/stories/epics"
  git -C "$d" checkout -q -b story/E07-US-901-demo
  mkdir -p "$s/E07-x" "$s/E08-y" "$d/scripts"
  mk_scan_packet "$s/E07-x/US-901-demo.md" in_progress scripts/a.sh
  mk_scan_packet "$s/E08-y/US-901-other.md" "done" scripts/b.sh
  git -C "$d" add -A
  gcommit "$d" "docs(E07-US-901): start"
  printf 'x\n' > "$d/scripts/z.sh"
  git -C "$d" add -A
  m="feat(US-901): bare"
  gcommit "$d" "$m"
  run env -C "$d" bash .harness/deviation-scan
  expect_out "US-901 (named by" "$w"
  expect_out "matches several packets" "$w"
  new_path msg; printf '%s\n\nWhy: z.\n' "$m" > "$REPLY"
  cd "$d" || return
  run bash "$BASE/scripts/commit-lint.sh" --message-file "$REPLY"
  expect_rc 1 "commit-lint (bare ID on the scan's epic branch)"
  expect_out "does not name story E07-US-901" "commit-lint (bare ID on the scan's epic branch)"
}

# --- AC10: skills call the scripts; the pattern lives only in the script -----------

case_skills_call_scripts() {
  local c="$BASE/.claude/skills/harness-git-commit/SKILL.md" p="$BASE/.claude/skills/harness-git-push/SKILL.md" f copy_re
  # The pattern a skill would carry if it copied the secret-file list.
  IFS= read -r copy_re <<'EOF'
id_rsa|\\\.env|`\.env\*`|`\*\.(key|pem|p12|crt|secret)`
EOF
  grep -qF 'bash scripts/secret-scan.sh --staged' "$c" || case_fail "harness-git-commit does not call 'bash scripts/secret-scan.sh --staged'"
  grep -qF 'bash scripts/commit-lint.sh --message-file' "$c" || case_fail "harness-git-commit does not call 'bash scripts/commit-lint.sh --message-file'"
  grep -qF 'git commit -F' "$c" || case_fail "harness-git-commit does not commit with 'git commit -F'"
  grep -qF "bash scripts/secret-scan.sh \"\$BASE..HEAD\"" "$p" || case_fail "harness-git-push does not call 'bash scripts/secret-scan.sh \"\$BASE..HEAD\"'"
  for f in "$BASE"/.claude/skills/*/SKILL.md; do
    if grep -qE "$copy_re" "$f"; then
      case_fail "${f#"$BASE"/} carries a copy of the secret-file pattern — point at scripts/secret-scan.sh instead"
    fi
  done
  for f in scripts/secret-scan.sh scripts/commit-lint.sh; do
    grep -qxF "$f" "$BASE/scripts/install-harness.sh" || case_fail "install manifest does not ship $f"
  done
}

# --- US-026: a scaffolded story names only story files that exist -------------------

# Every `<ID>...md` reference in the files new-story.sh creates must resolve under
# docs/stories/. The templates once named `US-XXX.workpad.md`, which became
# `<ID>.workpad.md` while the generator created `<ID>-<slug>.workpad.md`.
case_new_story_paths() {
  local fx f ref n
  new_fixture fx
  run bash "$fx/scripts/new-story.sh" US-901 path-probe
  expect_rc 0 "new-story.sh US-901 path-probe"
  run bash "$fx/scripts/new-story.sh" US-902 path-probe --high-risk
  expect_rc 0 "new-story.sh US-902 path-probe --high-risk"
  for f in "$fx"/docs/stories/US-901-path-probe.md "$fx"/docs/stories/US-901-path-probe.workpad.md \
           "$fx"/docs/stories/US-902-path-probe/*.md; do
    while IFS= read -r ref; do
      [ -f "$fx/docs/stories/$ref" ] || case_fail "${f#"$fx"/} names docs/stories/$ref, which new-story.sh did not create"
    done < <(grep -oE 'US-90[12][A-Za-z0-9/._-]*\.md' "$f" || true)
  done
}

# --- US-104: templates carry no copied boilerplate -----------------------------

# Stop Conditions is one line pointing at the Plan Deviation Protocol, the packet
# has no workpad pointer section, the normal workpad does not mirror the packet's
# AC and Validation, the pull skill records only a conflict-resolving sync, and
# tiny work states `Lane: tiny` instead of loading intake. A fresh packet still
# passes harness-check.
case_templates_no_boilerplate() {
  local fx t="$BASE/docs/templates" f bt=$'\x60'
  grep -qxF "Extra stop conditions: none. (The usual ones are in ${bt}docs/HARNESS.md${bt} →" "$t/story.md" \
    || case_fail "story.md: '## Stop Conditions' is not the one 'Extra stop conditions: none.' line"
  if grep -qF 'needs a file not in' "$t/story.md"; then
    case_fail "story.md restates the Plan Deviation Protocol triggers"
  fi
  if grep -qF 'Additionally, stop and follow' "$t/high-risk-story/execplan.md"; then
    case_fail "execplan.md restates the Plan Deviation Protocol triggers"
  fi
  for f in "$t/story.md" "$t/high-risk-story/execplan.md"; do
    if grep -qx '## Workpad' "$f"; then case_fail "${f#"$BASE"/} still has a '## Workpad' pointer section"; fi
  done
  if grep -qxE '## (Acceptance Criteria|Validation)' "$t/story.workpad.md"; then
    case_fail "story.workpad.md mirrors the packet's Acceptance Criteria or Validation"
  fi
  f="$BASE/.claude/skills/harness-git-pull/SKILL.md"
  if grep -qE 'HEAD SHA|HEAD: <short-sha>|rev-parse --short HEAD' "$f"; then
    case_fail "harness-git-pull still records the HEAD SHA after every sync"
  fi
  # deviation-scan diffs from the first workpad HEAD: line off story branches,
  # so the skill must still record the story's start commit, once.
  grep -qF 'HEAD: <sha> (story start)' "$f" \
    || case_fail "harness-git-pull no longer records the story's start commit (HEAD: <sha>) that deviation-scan reads as its diff base"
  grep -qF 'only when it resolved a conflict' "$f" \
    || case_fail "harness-git-pull does not limit the workpad record to a conflict-resolving sync"
  grep -qxF 'For every non-trivial task:' "$BASE/CLAUDE.md" || case_fail "CLAUDE.md task loop does not say 'For every non-trivial task:'"
  for f in "$BASE/CLAUDE.md" "$BASE/.claude/skills/harness-intake/SKILL.md"; do
    grep -qF "${bt}Lane: tiny${bt}" "$f" || case_fail "${f#"$BASE"/} does not tell tiny work to state 'Lane: tiny'"
    grep -qF '### Tiny' "$f" || case_fail "${f#"$BASE"/} does not point at the tiny lane definition"
  done
  new_fixture fx
  run bash "$fx/scripts/new-story.sh" US-903 fresh-probe
  expect_rc 0 "new-story.sh US-903 fresh-probe"
  run bash "$fx/scripts/new-story.sh" US-904 fresh-probe --high-risk
  expect_rc 0 "new-story.sh US-904 fresh-probe --high-risk"
  run bash "$fx/scripts/harness-check.sh"
  expect_rc 0 "harness-check (fresh normal and high-risk packets from the templates)"
}

# --- US-027: every packet rule of harness-check, after the one-pass rewrite ----------

# harness-check reads every packet and workpad in one awk pass. Each rule must
# still fire on its own packet, once, and the template placeholder
# "(status: open | ratified)" must not count as an open deviation.
case_harness_check_packet_rules() {
  local d s n sk want
  new_fixture d; s="$d/docs/stories"
  printf '# x\n\n## Status\n\ntodo\n' > "$s/US-911-noac.md"
  printf '# x\n\n## Acceptance Criteria\n\n- a\n\n## Status\n\n' > "$s/US-912-novalue.md"
  printf '# x\n\n## Status\n\nin progress\n\n## Acceptance Criteria\n' > "$s/US-913-bad.md"
  printf '# x\n\n## Status\n\nin_progress\n\n## Acceptance Criteria\n' > "$s/US-914-nowp.md"
  cat > "$s/US-915-fence.md" <<'EOF'
# x

## Status

todo

## Acceptance Criteria

```bash
x
```

```files
a.md
EOF
  printf '# x\n\n## Status\n\ndone\n\n## Acceptance Criteria\n\n## Evidence\n\n- ok\n' > "$s/US-916-dev.md"
  printf '### D1 — x  (status: open)\n### D2 — y  (status: open | ratified)\n' > "$s/US-916-dev.workpad.md"
  printf '# x\n\n## Status\n\ndone\n\n## Acceptance Criteria\n\n## Evidence\n\n- ok\n' > "$s/US-917-placeholder.md"
  printf '### D1 — <t>  (status: open | ratified)\n' > "$s/US-917-placeholder.workpad.md"
  mkdir -p "$s/US-918-hr"
  printf '# x\n\n## Status\n\ndone\n\n## Evidence\n\nPending.\n' > "$s/US-918-hr/execplan.md"
  printf '### D1 — x  (STATUS: OPEN)\n' > "$s/US-918-hr/workpad.md"
  printf '\n- [x] **probe** US-914 and US-913, again US-914\n' >> "$d/docs/ROADMAP.md"
  run env HARNESS_BUDGET_SKILL=1 bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (one packet per rule)"
  expect_out "US-911-noac.md: missing '## Acceptance Criteria'" "harness-check (no AC)"
  expect_out "US-912-novalue.md: '## Status' has no value" "harness-check (empty Status)"
  expect_out "US-913-bad.md: invalid status 'inprogress'" "harness-check (invalid status)"
  expect_out "US-914-nowp.md: status is in_progress but workpad 'docs/stories/US-914-nowp.workpad.md' is missing" "harness-check (no workpad)"
  expect_out "US-915-fence.md: a '\`\`\`files' fence is not closed" "harness-check (open files fence)"
  expect_out "US-916-dev.workpad.md: a '## Deviations' entry is still open" "harness-check (open deviation)"
  expect_no_out "US-917-placeholder.workpad.md" "harness-check (template placeholder deviation)"
  expect_out "US-918-hr/execplan.md: status is done but '## Evidence' still reads Pending" "harness-check (high-risk Pending)"
  expect_out "US-918-hr/workpad.md: a '## Deviations' entry is still open" "harness-check (high-risk open deviation)"
  n="$(printf '%s\n' "$OUT" | grep -c '^FAIL: ' || true)"
  [ "$n" -eq 10 ] || case_fail "harness-check (one packet per rule): expected 10 FAIL lines, got $n: $(printf '%s\n' "$OUT" | grep '^FAIL: ' | sed 's/ — .*//' | tr '\n' '|')"
  n="$(printf '%s\n' "$OUT" | grep 'ticked \[x\] but names' | cut -d' ' -f7 | tr '\n' ' ')"
  [ "$n" = "US-913, US-914, " ] || case_fail "harness-check (ROADMAP claim): expected US-913 then US-914, once each; got '$n'"
  n=0
  for sk in "$d"/.claude/skills/*/SKILL.md; do
    n=$((n + 1))
    want="${sk#"$d"/}: $(wc -l < "$sk" | tr -d ' ') lines, over budget (1)."
    expect_out "$want" "harness-check (HARNESS_BUDGET_SKILL=1)"
  done
  [ "$(printf '%s\n' "$OUT" | grep -c 'lines, over budget (1)\.' || true)" -eq "$n" ] \
    || case_fail "harness-check (HARNESS_BUDGET_SKILL=1): expected one warn per SKILL.md ($n)"
}

# --- US-041: the open-deviation gate reads entries ---------------------------------

# A done story US-<n>-dev in the fixture $1, with its workpad on stdin.
dev_story() {
  printf '# x\n\n## Status\n\ndone\n\n## Acceptance Criteria\n\n## Evidence\n\n- ok\n' > "$1/docs/stories/US-$2-dev.md"
  stdin_to "$1/docs/stories/US-$2-dev.workpad.md"
}

# Runs harness-check in $1 and compares the workpads it fails for an open
# deviation with the story numbers in $2 (ascending, space separated).
expect_open_devs() {
  local got="" line re='^FAIL: docs/stories/US-([0-9]*)-dev\.workpad\.md: .*still open'
  run bash "$1/scripts/harness-check.sh"
  while IFS= read -r line; do
    if [[ "$line" =~ $re ]]; then got+="${BASH_REMATCH[1]} "; fi
  done <<< "$OUT"
  [ "$got" = "$2 " ] || case_fail "$3: expected open deviations in '$2 ', got '$got'"
}

# Every entry that deviations.sh lists as open fails the gate, in any wording.
case_open_deviation_entries_fail() {
  local d; new_fixture d
  cp "$BASE/scripts/deviations.sh" "$d/scripts/"
  dev_story "$d" 921 <<< $'## Deviations\n\n### D1 — a  (status: open, lead decision pending)'
  dev_story "$d" 922 <<< $'## Deviations\n\n### D1 — a  (status: open — waiting on review)'
  dev_story "$d" 923 <<< $'## Notes\n\n### D1 - a ( Status : OPEN; asked )'
  dev_story "$d" 924 <<< $'## Deviations\n\n### D1 — a  (status: ratified)\n\n### D2 — b  (status: open)'
  dev_story "$d" 925 <<< $'## Deviations\r\n\r\n### D1 — a  (status: open, x)\r'
  dev_story "$d" 926 <<< $'## Deviations\n\n<!-- note -->\n\140\140\140\nx\n\140\140\140\n### D1 — shows \140<!--\140 (status: open, x)'
  dev_story "$d" 927 <<< $'## Deviations\n\n### D1 — a  (status: ratified, was open)'
  dev_story "$d" 928 <<< $'## Deviations\n\n### D1 — a  (status: open-ended)'
  dev_story "$d" 929 <<< $'## Deviations\n\n### D1 — shows \140<!--\140 (status: ratified)\n\n### D2 — b (status: open, x)\n\n<!-- a -->'
  expect_open_devs "$d" "921 922 923 924 925 926 929" "open entries"
  run bash "$d/scripts/deviations.sh" --status open
  [ "$(printf '%s\n' "$OUT" | grep -oE '^US-9[0-9]+' | tr '\n' ' ')" = "US-921 US-922 US-923 US-924 US-925 US-926 US-929 " ] \
    || case_fail "deviations.sh and the gate disagree on the open entries: $OUT"
}

# Text about an open deviation is not an open deviation.
case_open_deviation_text_passes() {
  local d; new_fixture d
  dev_story "$d" 931 <<< $'## Deviations\n\nNone.\n\n## Notes\n\n- The gate looked for \140(status: open)\140 anywhere.\n- \140### D1 — x (status: open)\140 is an example.\n\nThe entry D1 was (status: open) then.'
  dev_story "$d" 932 <<< $'## Deviations\n\n<!-- ### D1 — a (status: open) -->\n<!--\n### D2 — b (status: open)\n-->\nNone.'
  dev_story "$d" 933 <<< $'## Deviations\n\n\140\140\140\n### D1 — a (status: open)\n\140\140\140\n~~~~md\n\140\140\140\n### D2 — b (status: open)\n~~~\n### D3 — c (status: open)\n~~~~'
  dev_story "$d" 934 <<< $'## Deviations\n\n### D1 — a  (status: ratified)\n\nIt was (status: open) until the review.'
  dev_story "$d" 935 <<< $'## Deviations\n\n### D1 — <t>  (status: open | ratified)'
  dev_story "$d" 936 <<< $'## Deviations\n\n### D1 — a  (status: open)'
  # Nothing of the workpad before (an open entry in ## Deviations) carries over.
  dev_story "$d" 937 <<< $'A quote of (status: open) at the top.'
  expect_open_devs "$d" "936" "text that is not an entry"
}

# What failed before US-041 and may be an entry still fails.
case_open_deviation_in_doubt_fails() {
  local d; new_fixture d
  dev_story "$d" 941 <<< $'## Notes\n\n- D3 (status: open) a list item'
  dev_story "$d" 942 <<< $'## Notes\n\n**D1 (status: open).** bold'
  dev_story "$d" 943 <<< $'## Notes\n\n#### D2 — too deep (status: open)'
  dev_story "$d" 944 <<< $'## Notes\n\n### Deviation 7 — spelled out (status: open)'
  dev_story "$d" 945 <<< $'## Notes\n\n ###D4 — spaces (status: open)'
  dev_story "$d" 946 <<< $'## Deviations\n\n### D1 — (status: open) then (status: ratified)'
  dev_story "$d" 947 <<< $'## Deviations\n\n### D1 — (status: ratified) then (status: open)'
  dev_story "$d" 948 <<< $'## Notes\n\n### D1 — a title\n\n- What: x (status: open)'
  dev_story "$d" 949 <<< $'## Deviations\n\n| the API changed | (status: open) |'
  dev_story "$d" 950 <<< $'## Deviations\n\n### D1 — a (lead, status: open)'
  dev_story "$d" 951 <<< $'## Notes\n\n\140\140\140\nnever closed\n\n### D1 — a (status: open)'
  dev_story "$d" 952 <<< $'## Notes\n\n<!-- never closed\n\n### D1 — a (status: open)'
  dev_story "$d" 953 <<< $'## Deviations\n\n### D1 — a  (status: ratified)\n\n## Deviations, round 2\n\nThe API (status: open)'
  dev_story "$d" 954 <<< $'## Notes\n\n\140\140\140\nthe previous workpad leaves nothing behind\n\140\140\140'
  dev_story "$d" 955 <<< $'## Notes\n\nD1 (status: open) no marker'
  dev_story "$d" 960 <<< $'## Deviations\n\n### D1 — a  (status: ratified)\n\n### Also\n\nThe API (status: open)'
  # An open fence or comment ends with its workpad: the next entry is read.
  dev_story "$d" 939 <<< $'## Notes\n\n\140\140\140\nnever closed'
  dev_story "$d" 940 <<< $'### D1 — a (status: open)\n\n\140\140\140\nx\n\140\140\140'
  dev_story "$d" 958 <<< $'## Notes\n\n<!-- never closed'
  dev_story "$d" 959 <<< $'### D1 — a (status: open)\n\n<!-- x -->'
  expect_open_devs "$d" "940 941 942 943 944 945 946 947 948 949 950 951 952 953 955 959 960" "entries in doubt"
}

# --- US-031: one worktree per story ----------------------------------------------

# A scan repo plus story-worktree.sh and a bare origin holding main; local main
# is one unpushed commit ahead. Prints its path; worktrees go to <path>.wt.
mk_wt_repo() {
  local d e
  tpl_copy_repo wt && return 0
  d="$(mk_scan_repo)"; e="$d/docs/stories/epics"
  mkdir -p "$d/scripts" "$d/docs/stories/US-102-beta" "$e/E07-x" "$e/E02-y"
  cp "$BASE/scripts/story-worktree.sh" "$d/scripts/"
  mk_scan_packet "$d/docs/stories/US-101-alpha.md" in_progress src/a.js
  printf '# Workpad\n' > "$d/docs/stories/US-101-alpha.workpad.md"
  mk_scan_packet "$d/docs/stories/US-102-beta/execplan.md" in_progress src/b.js
  mk_scan_packet "$e/E07-x/US-007-big.md" todo
  mk_scan_packet "$e/E07-x/US-103-one.md" todo
  mk_scan_packet "$e/E02-y/US-103-two.md" todo
  git -C "$d" add -A
  gcommit "$d" packets
  git init -q --bare "$d.origin"
  git -C "$d" remote add origin "$d.origin"
  git -C "$d" push -q origin main
  git -C "$d" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
  mk_scan_packet "$d/docs/stories/US-104-unpushed.md" todo
  git -C "$d" add -A
  gcommit "$d" unpushed
  printf '%s\n' "$d"
}
wt() {  # $1 = repo, rest = story-worktree.sh arguments; run from the repo
  run wt_exec "$@"
}
# wt_exec <repo> <args...>: in run's $( ), which keeps the cd to itself, execs
# story-worktree.sh from the repo: one launch, where env -C cost two (US-092).
wt_exec() {
  cd "$1" || exit
  STORY_WORKTREE_DIR="$1.wt" exec bash scripts/story-worktree.sh "${@:2}"
}
wt_count() { git -C "$1" worktree list --porcelain | grep -c '^worktree '; }

# US-075: harness-check.sh, harness-doctor.sh, deviations.sh, story-worktree.sh
# and .harness/deviation-scan each found packets their own way, so a packet one
# saw could be invisible to another. All five now list them with
# scripts/list-packets.sh: one tree with the edge paths, four packets named
# US-001 and two with another ID new-story.sh accepts (BUG-), and each script
# must name exactly those six packets (and deviations.sh exactly their workpads).
case_packet_listers_agree() {
  local d s e p w want wpads other owps all allw skip ln=""; d="$(mk_scan_repo)"; s="$d/docs/stories"; e="$s/epics"
  cp "$BASE/scripts/harness-check.sh" "$BASE/scripts/harness-doctor.sh" \
    "$BASE/scripts/deviations.sh" "$BASE/scripts/story-worktree.sh" "$d/scripts/"
  printf '# Harness\n' > "$d/docs/HARNESS.md"
  mkdir -p "$s/US-001-b" "$s/US-001-e/US-001-e2" "$s/artifacts" "$e/E01-x/US-001-d" \
    "$e/E01-x/artifacts" "$e/E7-old" "$e/E070-misc/US-004-i" "$e/E100-big" "$e/Edrafts" \
    "$e/E1x-bad"
  want="docs/stories/US-001-a.md
docs/stories/US-001-b/execplan.md
docs/stories/epics/E01-x/US-001-c.md
docs/stories/epics/E01-x/US-001-d/execplan.md"
  wpads="docs/stories/US-001-a.workpad.md
docs/stories/US-001-b/workpad.md
docs/stories/epics/E01-x/US-001-c.workpad.md
docs/stories/epics/E01-x/US-001-d/workpad.md"
  # Epic folders are E, any number of digits, a dash (E7, E070 and E100 too),
  # as story-worktree.sh, harness-check.sh and deviations.sh read them.
  other="docs/stories/BUG-002-k.md
docs/stories/epics/E01-x/BUG-003-m.md
docs/stories/epics/E070-misc/US-004-i/execplan.md
docs/stories/epics/E100-big/US-005-q.md
docs/stories/epics/E7-old/US-003-h.md"
  owps="docs/stories/BUG-002-k.workpad.md
docs/stories/epics/E01-x/BUG-003-m.workpad.md
docs/stories/epics/E070-misc/US-004-i/workpad.md
docs/stories/epics/E100-big/US-005-q.workpad.md
docs/stories/epics/E7-old/US-003-h.workpad.md"
  all="$(LC_ALL=C sort <<< "$want"$'\n'"$other")"
  allw="$(LC_ALL=C sort <<< "$wpads"$'\n'"$owps")"
  # Not packets: a bundle subfolder, artifacts/, an epic folder that is not E,
  # digits and a dash, a name without a story ID, a README, and a link (when
  # this system can make one).
  skip="docs/stories/plan-v2.md
docs/stories/US-001-e/US-001-e2/execplan.md
docs/stories/artifacts/US-001-f.md
docs/stories/epics/E01-x/artifacts/US-001-g.md
docs/stories/epics/Edrafts/US-001-n.md
docs/stories/epics/E1x-bad/US-001-p.md"
  while IFS= read -r p; do
    printf '# x\n\n## Status\n\nbogus\n\n## Validation\n\nvalidate.sh integration\n' > "$d/$p"
  done <<< "$all"$'\n'"$skip"
  while IFS= read -r w; do
    printf '# W\n\n## Deviations\n\n### D1 — x  (status: open)\n' > "$d/$w"
  done <<< "$allw"$'\n''docs/stories/epics/Edrafts/US-001-n.workpad.md'$'\n''docs/stories/epics/E1x-bad/US-001-p.workpad.md'
  printf '# Stories\n' > "$s/README.md"
  if (cd "$s" && MSYS=winsymlinks:nativestrict ln -s US-001-a.md US-001-j.md) 2>/dev/null && [ -L "$s/US-001-j.md" ]; then
    ln="docs/stories/US-001-j.md"; skip="$skip"$'\n'"$ln"
    git -C "$d" config core.symlinks true
  fi
  git -C "$d" add -A
  gcommit "$d" packets

  run bash "$d/scripts/list-packets.sh"
  [ "$OUT" = "$all" ] || case_fail "list-packets.sh: expected the nine packets, got: $(tr '\n' ' ' <<< "$OUT")"
  run bash "$d/scripts/list-packets.sh" --ref main
  [ "$OUT" = "$all" ] || case_fail "list-packets.sh --ref main: expected the nine packets, got: $(tr '\n' ' ' <<< "$OUT")"
  run bash "$d/scripts/list-packets.sh" --workpads
  [ "$OUT" = "$allw" ] || case_fail "list-packets.sh --workpads: expected the nine workpads, got: $(tr '\n' ' ' <<< "$OUT")"

  run bash "$d/scripts/harness-check.sh"
  while IFS= read -r p; do expect_out "FAIL: $p: invalid status 'bogus'" "harness-check.sh (packet $p)"; done <<< "$all"
  while IFS= read -r p; do expect_no_out "$p:" "harness-check.sh (not a packet: $p)"; done <<< "$skip"
  run bash "$d/scripts/harness-doctor.sh"
  while IFS= read -r p; do expect_out "problem: $p expects 'validate.sh integration'" "harness-doctor.sh (packet $p)"; done <<< "$all"
  while IFS= read -r p; do expect_no_out "problem: $p " "harness-doctor.sh (not a packet: $p)"; done <<< "$skip"
  run bash "$d/scripts/deviations.sh"
  while IFS= read -r w; do expect_out "| $w" "deviations.sh (workpad $w)"; done <<< "$allw"
  expect_no_out "Edrafts" "deviations.sh (no workpad in Edrafts)"
  expect_no_out "E1x-bad" "deviations.sh (no workpad in E1x-bad)"
  wt "$d" start US-001
  expect_out "several packets carry US-001 on main: US-001-a, US-001-b, E01-US-001-c, E01-US-001-d — name one" "story-worktree.sh start US-001"
  wt "$d" start BUG-002
  expect_out "branch: story/BUG-002-k" "story-worktree.sh start BUG-002"
  run bash "$d.wt/BUG-002-k/.harness/deviation-scan"
  expect_out "story packet = docs/stories/BUG-002-k.md" "deviation-scan (story/BUG-002-k)"
  git -C "$d" checkout -q -b story/US-001-z
  run bash "$d/.harness/deviation-scan"
  expect_out "several packets carry id US-001" "deviation-scan (story/US-001-z)"
  while IFS= read -r p; do expect_out "    $p" "deviation-scan (packet $p)"; done <<< "$want"
  while IFS= read -r p; do expect_no_out "$p" "deviation-scan (not a packet: $p)"; done <<< "$skip"

  # Without the lister, each script says so, and checks nothing.
  rm "$d/scripts/list-packets.sh"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 2 "harness-check.sh (no lister)"
  expect_out "could not list the story packets with scripts/list-packets.sh" "harness-check.sh (no lister)"
  run bash "$d/scripts/harness-doctor.sh"
  expect_rc 2 "harness-doctor.sh (no lister)"
  expect_out "could not list the story packets with scripts/list-packets.sh" "harness-doctor.sh (no lister)"
  run bash "$d/scripts/deviations.sh"
  expect_rc 2 "deviations.sh (no lister)"
  expect_out "could not list the workpads with scripts/list-packets.sh" "deviations.sh (no lister)"
  run bash "$d/.harness/deviation-scan"
  expect_rc 2 "deviation-scan (no lister)"
  expect_out "could not list the story packets with scripts/list-packets.sh" "deviation-scan (no lister)"
  git -C "$d" checkout -q main
  wt "$d" start US-001
  expect_rc 1 "story-worktree.sh start (no lister)"
  expect_out "could not list the story packets on main with scripts/list-packets.sh" "story-worktree.sh start (no lister)"
}

case_story_worktree_start() {
  local d first; d="$(mk_wt_repo)"
  wt "$d" start US-101
  expect_rc 0 "start US-101"
  expect_out "branch: story/US-101-alpha" "start US-101"
  expect_out "/US-101-alpha" "start US-101 (path)"
  first="$(grep '^worktree: ' <<< "$OUT")"
  [ "$(git -C "$d.wt/US-101-alpha" rev-parse --abbrev-ref HEAD)" = story/US-101-alpha ] \
    || case_fail "start US-101: wrong branch in the new worktree"
  [ "$(git -C "$d" rev-parse story/US-101-alpha)" = "$(git -C "$d" rev-parse origin/main)" ] \
    || case_fail "start US-101: the branch does not start at origin/main"
  if git -C "$d" rev-parse --verify -q 'story/US-101-alpha@{u}' >/dev/null 2>&1; then
    case_fail "start US-101: the story branch must have no upstream"
  fi
  wt "$d" start US-101
  expect_rc 0 "second start US-101"
  [ "$(grep '^worktree: ' <<< "$OUT")" = "$first" ] || case_fail "second start: expected '$first', got: $OUT"
  [ "$(wt_count "$d")" -eq 2 ] || case_fail "second start: expected 2 worktrees, got $(wt_count "$d")"
  wt "$d" path US-101
  expect_rc 0 "path US-101"
  [ "worktree: $OUT" = "$first" ] || case_fail "path US-101: expected the path of '$first', got: $OUT"
  wt "$d" path US-102
  expect_rc 1 "path US-102 (no worktree)"
  wt "$d" start
  expect_rc 2 "start without an ID"
}

case_story_worktree_start_epic() {
  local d; d="$(mk_wt_repo)"
  wt "$d" start US-007
  expect_rc 0 "start US-007 (epic packet)"
  expect_out "branch: story/E07-US-007-big" "start US-007"
  wt "$d" start E02-US-103
  expect_rc 0 "start E02-US-103 (id repeated across epics)"
  expect_out "branch: story/E02-US-103-two" "start E02-US-103"
  wt "$d" path E07-US-103
  expect_rc 1 "path E07-US-103 (only E02 has a worktree)"
}

case_story_worktree_start_errors() {
  local d; d="$(mk_wt_repo)"
  wt "$d" start US-10
  expect_rc 1 "start US-10 (unknown id, prefix of US-101)"
  expect_out "no packet for US-10 on origin/main" "start US-10"
  wt "$d" start US-104
  expect_rc 1 "start US-104 (packet not pushed)"
  expect_out "push" "start US-104 names the fix"
  wt "$d" start US-103
  expect_rc 1 "start US-103 (two packets)"
  expect_out "E07-US-103" "start US-103 lists the epic-qualified ids"
  mkdir -p "$d.wt/US-101-alpha"
  wt "$d" start US-101
  expect_rc 1 "start US-101 (occupied path)"
  expect_out "already exists" "start US-101 (occupied path)"
  if git -C "$d" rev-parse --verify -q story/US-101-alpha >/dev/null; then
    case_fail "start US-101 (occupied path): left a branch behind"
  fi
}

# --- US-052: a story names the stories that block it ----------------------------

# Writes packet $2 of repo $1 with status $3 and, when lines follow, a
# ## Blocked By section holding them; then puts main on the remote.
push_packet() {
  local d="$1" f="$1/docs/stories/$2"
  mk_scan_packet "$f" "$3"
  if [ "$#" -gt 3 ]; then
    { printf '\n## Blocked By\n\n'; printf '%s\n' "${@:4}"; } >> "$f"
  fi
  git -C "$d" add -A
  gcommit "$d" "$2 $3"
  git -C "$d" push -q origin main
}

case_story_worktree_start_blocked() {
  local d epic=epics/E07-x/US-007-big.md
  d="$(mk_wt_repo)"
  push_packet "$d" US-105-eta.md todo '- US-101' '- E07-US-007: the schema'
  wt "$d" start US-105
  expect_rc 1 "start US-105 (two blockers not done)"
  expect_out "US-105-eta is blocked by US-101 (in_progress), E07-US-007 (todo)" "start US-105 (two blockers)"
  expect_out "status done on origin/main" "start US-105 names the fix"
  expect_out "Ask the human before you take one out of ## Blocked By" "start US-105 (removing a blocker needs the human)"
  [ "$(wt_count "$d")" -eq 1 ] || case_fail "start US-105 (blocked): made a worktree"
  if git -C "$d" rev-parse --verify -q story/US-105-eta >/dev/null; then
    case_fail "start US-105 (blocked): made a branch"
  fi
  push_packet "$d" US-101-alpha.md "done"
  # done on the local main only is not landed.
  mk_scan_packet "$d/docs/stories/$epic" "done"
  git -C "$d" add -A
  gcommit "$d" "US-007 done, not pushed"
  wt "$d" start US-105
  expect_rc 1 "start US-105 (one blocker done, one done only on local main)"
  expect_out "is blocked by E07-US-007 (todo)" "start US-105 (one blocker left)"
  expect_no_out "US-101" "start US-105 (a done blocker is not named)"
  git -C "$d" push -q origin main
  wt "$d" start US-105
  expect_rc 0 "start US-105 (all blockers done)"
  expect_out "branch: story/US-105-eta" "start US-105 (all blockers done)"
  # A blocker added after the start stops the next start as well.
  push_packet "$d" US-105-eta.md todo '- E07-US-007' '- US-102'
  wt "$d" start US-105
  expect_rc 1 "start US-105 (blocker added after the start)"
  expect_out "is blocked by US-102 (in_progress)" "start US-105 (blocker added after the start)"
}

# The stories that only read state are pushed together (US-091: three pushes
# in place of seven); each start reads its own packet.
case_story_worktree_blocked_by_ids() {
  local d st
  d="$(mk_wt_repo)"; st="$d/docs/stories"
  # US-105: a blocker with no packet; US-107: a blocker two packets carry;
  # US-106: a high-risk story lists its blockers in execplan.md.
  mk_scan_packet "$st/US-105-eta.md" todo; printf '\n## Blocked By\n\n- US-999\n' >> "$st/US-105-eta.md"
  mk_scan_packet "$st/US-107-iota.md" todo; printf '\n## Blocked By\n\n- US-103\n' >> "$st/US-107-iota.md"
  mkdir -p "$st/US-106-theta"
  push_packet "$d" US-106-theta/execplan.md todo '- US-101'
  wt "$d" start US-105
  expect_rc 1 "start US-105 (unknown blocker)"
  expect_out "## Blocked By of US-105-eta on origin/main lists US-999" "start US-105 (unknown blocker)"
  expect_out "no packet for US-999 on origin/main" "start US-105 (unknown blocker)"
  mk_git_shim "$d.shim"
  run env -C "$d" STORY_WORKTREE_DIR="$d.wt" PATH="$d.shim:$PATH" GIT_FAIL_ON='* show *' bash scripts/story-worktree.sh start US-105
  expect_rc 1 "start US-105 (the packet cannot be read)"
  expect_out "Error: could not read docs/stories/US-105-eta.md on origin/main" "start US-105 (the packet cannot be read)"
  wt "$d" start US-107
  expect_rc 1 "start US-107 (ambiguous blocker)"
  expect_out "name one: E02-US-103, E07-US-103" "start US-107 (ambiguous blocker names the fix)"
  wt "$d" start US-106
  expect_rc 1 "start US-106 (blocked high-risk story)"
  expect_out "US-106-theta is blocked by US-101 (in_progress)" "start US-106"
  # The epic form picks one of the two; a high-risk blocker's status is in its
  # execplan.md.
  mk_scan_packet "$st/epics/E02-y/US-103-two.md" "done"
  push_packet "$d" US-108-kappa.md todo '- E02-US-103' '- US-102'
  wt "$d" start US-108
  expect_rc 1 "start US-108 (bundle blocker not done)"
  expect_out "is blocked by US-102 (in_progress) —" "start US-108 (bundle blocker)"
  # When git cat-file fails, each blocker is read on its own, with the same answer.
  run env -C "$d" STORY_WORKTREE_DIR="$d.wt" PATH="$d.shim:$PATH" GIT_FAIL_ON='* cat-file *' bash scripts/story-worktree.sh start US-108
  expect_rc 1 "start US-108 (git cat-file fails)"
  expect_out "US-108-kappa is blocked by US-102 (in_progress) —" "start US-108 (git cat-file fails)"
  # And when the packet of a blocker cannot be read then either, start says which.
  mkdir "$d.shim2"; hash git
  printf '#!/bin/sh\ncase "$*" in *cat-file*|*"show origin/main:docs/stories/US-102-beta/"*) echo "shim: git $*: failed" >&2; exit 1 ;; esac\nexec "%s" "$@"\n' \
    "${BASH_CMDS[git]}" > "$d.shim2/git"
  chmod +x "$d.shim2/git"
  run env -C "$d" STORY_WORKTREE_DIR="$d.wt" PATH="$d.shim2:$PATH" bash scripts/story-worktree.sh start US-108
  expect_rc 1 "start US-108 (git cat-file fails, a blocker's packet cannot be read)"
  expect_out "## Blocked By of US-108-kappa on origin/main lists US-102 (fix it there if the ID is wrong): shim: git show" "start US-108 (a blocker's packet cannot be read)"
  push_packet "$d" US-102-beta/execplan.md "done"
  wt "$d" start US-108
  expect_rc 0 "start US-108 (epic-qualified and bundle blockers done)"
}

# Each way to write the section is a packet of its own (US-201 to US-224), all
# pushed in one commit, so that each start reads only its packet (US-091: one
# push in place of one per shape). The outcome of a start depends only on its
# packet and on the blockers' status, which no start changes.
case_story_worktree_blocked_by_format() {
  local d s f bt t id line shape tpl n=216
  d="$(mk_wt_repo)"; s="$d/docs/stories"; printf -v bt '\140'
  # blocked <file> <line...>: a todo packet whose ## Blocked By holds the lines.
  blocked() {
    local f="$s/$1"; shift
    mk_scan_packet "$f" todo
    { printf '\n## Blocked By\n\n'; printf '%s\n' "$@"; } >> "$f"
  }
  # Every way to write a blocker; US-999 is only a note and never looked up.
  blocked US-201-a.md \
    "- **US-101**, [US-007](epics/E07-x/US-007-big.md) and ${bt}E02-US-103$bt - after US-999" \
    '  the note goes on here, with UTF-8' \
    '  - and in a sub-bullet' \
    'US-102-beta'
  blocked US-202-b.md '- after US-101'
  blocked US-203-c.md '- US-101' 'and the schema story'
  # "Blocked by" in lower case, with trailing blanks, is the same section.
  mk_scan_packet "$s/US-204-d.md" todo
  printf '\n## Blocked by  \n\n- US-101\n' >> "$s/US-204-d.md"
  # The templates as shipped block nothing, and a bullet under their heading
  # does: US-205/US-206 from story.md, US-207/US-208 from execplan.md.
  id=205
  for t in story.md high-risk-story/execplan.md; do
    IFS= read -r -d '' tpl < "$BASE/docs/templates/$t" || true
    case $'\n'"$tpl" in *$'\n## Blocked By'*) ;; *) case_fail "template $t: no ## Blocked By section" ;; esac
    printf '%s' "${tpl//US-XXX/US-$id}" > "$s/US-$id-shipped.md"
    f="$s/US-$((id + 1))-blocked.md"
    printf '%s' "${tpl//US-XXX/US-$((id + 1))}" > "$f.src"
    while IFS= read -r line || [ -n "$line" ]; do
      printf '%s\n' "$line"
      case "$line" in "## Blocked By"*) printf '\n- US-101\n' ;; esac
    done < "$f.src" > "$f"
    rm "$f.src"
    id=$((id + 2))
  done
  # None, comments and fenced examples block nothing; neither does a later section.
  f="$s/US-209-g.md"; mk_scan_packet "$f" todo
  { printf '\n<!--\n## Blocked By\n\n- US-101\n-->\n\n%s\n## Blocked By\n- US-101\n%s\n' "$bt$bt$bt" "$bt$bt$bt"
    printf '\n## Blocked By <!-- optional -->\n\n<!-- one per bullet:\n- US-101\n-->\n- None.\n'
    printf '\n## Design Notes\n\n- US-101 is a neighbour.\n'
  } >> "$f"
  # Only a heading that is exactly "## Blocked By" opens the section.
  f="$s/US-210-h.md"; mk_scan_packet "$f" todo
  printf '\n## Blocked by upstream vendor\n\n- US-101\nTheir API is not out yet.\n' >> "$f"
  # A fenced block inside the section blocks nothing; one it leaves open is refused.
  blocked US-211-i.md '- None.' "$bt$bt$bt" '- US-101' "$bt$bt$bt"
  blocked US-212-j.md "$bt$bt$bt" '- US-101'
  # A fence left open before the section would hide it, so it is refused too.
  f="$s/US-213-k.md"; mk_scan_packet "$f" todo
  printf '\n%s\n\n## Blocked By\n\n- US-101\n' "$bt$bt$bt" >> "$f"
  # With no Blocked By heading in the packet, a fence left open blocks nothing.
  f="$s/US-214-l.md"; mk_scan_packet "$f" todo
  printf '\n## Notes\n\n%s\n- US-101\n' "$bt$bt$bt" >> "$f"
  # Two spaces or tabs in the heading still open the section.
  f="$s/US-215-m.md"; mk_scan_packet "$f" todo
  printf '\n##  Blocked By\n\n- US-101\n' >> "$f"
  f="$s/US-216-n.md"; mk_scan_packet "$f" todo
  printf '\n##\tBlocked\tBy\t\n\n- US-101\n' >> "$f"
  # A line that looks like the heading, when no section is read, is refused:
  # US-217 to US-222, one per shape.
  for shape in '<!-- draft\n\n## Blocked By' '## Blocked By ##' ' ## Blocked By' \
      '## Blocked By <!-- note\nmore -->' '## **Blocked By**' '## Blocked By:'; do
    n=$((n + 1)); f="$s/US-$n-o.md"; mk_scan_packet "$f" todo
    printf '\n%b\n\n- US-101\n' "$shape" >> "$f"
  done
  # A comment left open in the section is refused like an open fence.
  blocked US-223-p.md '<!-- one per bullet' '- US-101'
  # A semicolon separates IDs too.
  blocked US-224-q.md '- US-102; US-101'
  git -C "$d" add -A; gcommit "$d" "every shape of ## Blocked By"; git -C "$d" push -q origin main

  wt "$d" start US-201
  expect_rc 1 "start US-201 (bold, link, code, several IDs, a bare line)"
  expect_out "is blocked by US-101 (in_progress), US-007 (todo), E02-US-103 (todo), US-102 (in_progress) —" "start US-201 (every ID is read)"
  wt "$d" start US-202
  expect_rc 1 "start US-202 (ID not first)"
  expect_out "cannot read this line of ## Blocked By in US-202-b on origin/main: '- after US-101'" "start US-202 (ID not first)"
  wt "$d" start US-203
  expect_rc 1 "start US-203 (a line of prose)"
  expect_out ": 'and the schema story' — start each bullet with a story ID" "start US-203 (a line of prose)"
  wt "$d" start US-204
  expect_rc 1 "start US-204 (## Blocked by)"
  id=205
  for t in story.md high-risk-story/execplan.md; do
    wt "$d" start "US-$id"
    expect_rc 0 "start US-$id ($t as shipped)"
    wt "$d" start "US-$((id + 1))"
    expect_rc 1 "start US-$((id + 1)) ($t with a blocker)"
    expect_out "is blocked by US-101 (in_progress)" "start US-$((id + 1)) ($t with a blocker)"
    id=$((id + 2))
  done
  wt "$d" start US-209
  expect_rc 0 "start US-209 (None, comments, fenced example)"
  wt "$d" start US-210
  expect_rc 0 "start US-210 (## Blocked by upstream vendor)"
  wt "$d" start US-211
  expect_rc 0 "start US-211 (fenced block inside the section)"
  wt "$d" start US-212
  expect_rc 1 "start US-212 (fence left open)"
  expect_out "'a fenced block that is never closed'" "start US-212 (fence left open)"
  wt "$d" start US-213
  expect_rc 1 "start US-213 (fence left open before the section)"
  expect_out "'a fenced block that is never closed'" "start US-213 (fence left open before the section)"
  expect_out "close the fence" "start US-213 (fence left open: the hint fits)"
  wt "$d" start US-214
  expect_rc 0 "start US-214 (fence left open, no ## Blocked By)"
  wt "$d" start US-215
  expect_rc 1 "start US-215 (##  Blocked By)"
  expect_out "is blocked by US-101 (in_progress)" "start US-215 (##  Blocked By)"
  wt "$d" start US-216
  expect_rc 1 "start US-216 (heading with tabs)"
  expect_out "is blocked by US-101 (in_progress)" "start US-216 (heading with tabs)"
  n=216
  for shape in '<!-- draft\n\n## Blocked By' '## Blocked By ##' ' ## Blocked By' \
      '## Blocked By <!-- note\nmore -->' '## **Blocked By**' '## Blocked By:'; do
    n=$((n + 1))
    wt "$d" start "US-$n"
    expect_rc 1 "start US-$n (look-alike heading: $shape)"
    expect_out "a line looks like that heading but is not read as one (" "start US-$n (look-alike heading: $shape)"
    expect_out "on its own line, outside any comment or fenced block" "start US-$n (look-alike heading: $shape)"
  done
  wt "$d" start US-223
  expect_rc 1 "start US-223 (comment left open)"
  expect_out "'an HTML comment that is never closed' — close the comment" "start US-223 (comment left open)"
  wt "$d" start US-224
  expect_rc 1 "start US-224 (IDs split by ;)"
  expect_out "is blocked by US-102 (in_progress), US-101 (in_progress) —" "start US-224 (IDs split by ;)"
}

case_story_worktree_remove() {
  local d w; d="$(mk_wt_repo)"; w="$d.wt/US-101-alpha"
  wt "$d" remove US-101
  expect_rc 0 "remove US-101 (nothing to remove)"
  expect_out "skip" "remove US-101 (nothing to remove)"
  wt "$d" start US-101
  expect_rc 0 "start US-101"
  printf 'x\n' > "$w/new.txt"
  wt "$d" remove US-101
  expect_rc 1 "remove US-101 (untracked file)"
  expect_out "uncommitted" "remove US-101 (untracked file)"
  [ -f "$w/new.txt" ] || case_fail "remove US-101 (dirty): the worktree lost its file"
  git -C "$w" add new.txt
  gcommit "$w" work
  wt "$d" remove US-101
  expect_rc 1 "remove US-101 (unlanded commit)"
  expect_out "not on origin/main" "remove US-101 (unlanded commit)"
  [ -f "$w/new.txt" ] || case_fail "remove US-101 (unlanded): the worktree is gone"
  git -C "$d" rev-parse --verify -q story/US-101-alpha >/dev/null || case_fail "remove US-101 (unlanded): the branch is gone"
  git -C "$w" push -q origin HEAD:main
  run env -C "$w" STORY_WORKTREE_DIR="$d.wt" bash scripts/story-worktree.sh remove US-101
  expect_rc 1 "remove US-101 from inside its worktree"
  expect_out "inside" "remove US-101 from inside its worktree"
  wt "$d" remove US-101
  expect_rc 0 "remove US-101 (landed)"
  expect_out "removed:" "remove US-101 (landed)"
  [ ! -e "$w" ] || case_fail "remove US-101 (landed): the folder is still there"
  if git -C "$d" rev-parse --verify -q story/US-101-alpha >/dev/null; then
    case_fail "remove US-101 (landed): the branch is still there"
  fi
}

# Two stories in_progress at once: the scan exits 2 on main, but resolves each
# worktree's own packet from its branch.
case_story_worktree_scan_parallel() {
  local d; d="$(mk_wt_repo)"
  run bash "$d/.harness/deviation-scan"
  expect_rc 2 "deviation-scan (main, two in_progress)"
  expect_out "2 stories are in_progress" "deviation-scan (main)"
  wt "$d" start US-101
  expect_rc 0 "start US-101"
  wt "$d" start US-102
  expect_rc 0 "start US-102"
  run env -C "$d.wt/US-101-alpha" bash .harness/deviation-scan
  expect_rc 0 "deviation-scan (worktree US-101)"
  expect_out "story packet = docs/stories/US-101-alpha.md" "deviation-scan (worktree US-101)"
  run env -C "$d.wt/US-102-beta" bash .harness/deviation-scan
  expect_rc 0 "deviation-scan (worktree US-102)"
  expect_out "story packet = docs/stories/US-102-beta" "deviation-scan (worktree US-102)"
}

# The supervise findings on US-031: states in which `remove` lost work or
# called an unpushed commit landed.
case_story_worktree_remove_hidden_work() {
  local d w flag; d="$(mk_wt_repo)"; w="$d.wt/US-101-alpha"
  wt "$d" start US-101
  expect_rc 0 "start US-101"
  git -C "$d" config status.showUntrackedFiles no
  printf 'x\n' > "$w/new.txt"
  wt "$d" remove US-101
  expect_rc 1 "remove (untracked file hidden by status.showUntrackedFiles=no)"
  expect_out "uncommitted" "remove (status.showUntrackedFiles=no)"
  [ -f "$w/new.txt" ] || case_fail "remove: the hidden untracked file is gone"
  rm "$w/new.txt"
  for flag in skip-worktree assume-unchanged; do
    git -C "$w" update-index "--$flag" README.md
    printf 'edited\n' > "$w/README.md"
    wt "$d" remove US-101
    expect_rc 1 "remove (edit hidden by --$flag)"
    expect_out "README.md" "remove (edit hidden by --$flag) names the file"
    [ -f "$w/README.md" ] || case_fail "remove: the edit hidden by --$flag is gone"
    git -C "$w" update-index "--no-$flag" README.md
    git -C "$w" checkout -q -- README.md
  done
  git -C "$w" checkout -q --detach
  wt "$d" remove US-101
  expect_rc 1 "remove (detached HEAD)"
  expect_out "not on story/US-101-alpha" "remove (detached HEAD)"
  git -C "$w" checkout -q story/US-101-alpha
  mv "$w" "$d.moved"
  wt "$d" remove US-101
  expect_rc 1 "remove (worktree folder moved)"
  expect_out "git worktree repair" "remove (worktree folder moved)"
  git -C "$d" rev-parse --verify -q story/US-101-alpha >/dev/null || case_fail "remove (folder moved): the branch is gone"
  wt "$d" start US-102
  expect_rc 0 "start US-102 (another worktree's folder is missing)"
  mv "$d.moved" "$w"
  git -C "$w" status >/dev/null 2>&1 || case_fail "start US-102 dropped the metadata of a worktree whose folder was away"
  git -C "$d" worktree remove "$w"
  git -C "$d" checkout -q story/US-101-alpha
  wt "$d" remove US-101
  expect_rc 1 "remove (story branch in the main working tree)"
  expect_out "main working tree" "remove (story branch in the main working tree)"
}

case_story_worktree_landed_is_remote() {
  local d w; d="$(mk_wt_repo)"; w="$d.wt/US-101-alpha"
  wt "$d" start US-101
  expect_rc 0 "start US-101"
  printf 'x\n' > "$w/new.txt"
  git -C "$w" add new.txt
  gcommit "$w" work
  git -C "$d" -c user.name=t -c user.email=t@example.invalid merge -q -m m story/US-101-alpha
  run env DEVIATION_MAIN=main STORY_WORKTREE_DIR="$d.wt" bash "$d/scripts/story-worktree.sh" remove US-101
  expect_rc 1 "remove (landed only on local main, DEVIATION_MAIN=main)"
  expect_out "remote" "remove (DEVIATION_MAIN=main)"
  # A remote whose default branch is neither main nor master, origin/HEAD unset.
  git -C "$d.origin" branch -m main trunk
  git -C "$d" symbolic-ref -d refs/remotes/origin/HEAD
  git -C "$d" update-ref -d refs/remotes/origin/main
  wt "$d" remove US-101
  expect_rc 1 "remove (no remote main branch known)"
  expect_out "git remote set-head origin -a" "remove (no remote main branch known)"
  [ -f "$w/new.txt" ] || case_fail "remove (unpushed): the worktree is gone"
  # Landed by another clone: only a fetch can tell.
  git -C "$d" fetch -q origin
  git -C "$d" remote set-head origin trunk
  git clone -q "$d.origin" "$d.clone" 2>/dev/null
  git -C "$d.clone" fetch -q "$d" story/US-101-alpha
  git -C "$d.clone" push -q origin FETCH_HEAD:trunk
  wt "$d" remove US-101
  expect_rc 0 "remove (landed on trunk by another clone)"
}

case_story_worktree_resume() {
  local d w p; d="$(mk_wt_repo)"; w="$d.wt/US-101-alpha"
  # A rebase that stops on a conflict leaves HEAD detached.
  wt "$d" start US-101
  expect_rc 0 "start US-101"
  git -C "$d" worktree move "$w" "$d.elsewhere"; w="$d.elsewhere"
  printf 'story\n' > "$w/README.md"; git -C "$w" add -A; gcommit "$w" story
  git -C "$d" checkout -q -b side origin/main
  printf 'side\n' > "$d/README.md"; git -C "$d" add -A; gcommit "$d" side
  git -C "$d" push -q origin side:main
  if git -C "$w" -c user.name=t -c user.email=t@example.invalid rebase -q origin/main >/dev/null 2>&1; then
    case_fail "fixture: the rebase should stop on a conflict"
  fi
  wt "$d" path US-101
  expect_rc 0 "path US-101 (mid-rebase)"
  p="$OUT"
  wt "$d" start US-101
  expect_rc 0 "start US-101 (mid-rebase)"
  expect_out "worktree: $p" "start US-101 (mid-rebase) reports the same worktree"
  expect_out "warn:" "start US-101 (mid-rebase)"
  git -C "$w" rebase --abort
  # The branch exists, its worktree does not: the commits are picked up again.
  git -C "$d" worktree remove "$w"
  wt "$d" start US-101
  expect_rc 0 "start US-101 (branch without a worktree)"
  [ "$(cat "$d.wt/US-101-alpha/README.md")" = story ] || case_fail "start US-101: the existing branch was not reused"
  # A second branch for the same story is refused, by name.
  git -C "$d" branch -m story/US-101-alpha story/US-101-old
  wt "$d" start US-101
  expect_rc 1 "start US-101 (packet renamed after start)"
  expect_out "git branch -m story/US-101-old story/US-101-alpha" "start US-101 (packet renamed)"
  git -C "$d" branch story/US-101-more
  wt "$d" remove US-101
  expect_rc 1 "remove US-101 (two branches)"
  expect_out "several branches" "remove US-101 (two branches)"
}

# Only top-level and epic packets count, as in deviation-scan.
case_story_worktree_packet_lookup() {
  local d s; d="$(mk_wt_repo)"; s="$d/docs/stories"
  mkdir -p "$s/archive" "$s/epics/E08-đăng-nhập"
  mk_scan_packet "$s/archive/US-050-old.md" todo
  mk_scan_packet "$s/US-102-beta/US-102-appendix.md" todo
  mk_scan_packet "$s/epics/E08-đăng-nhập/US-008-login.md" todo
  git -C "$d" add -A
  gcommit "$d" more
  git -C "$d" push -q origin main
  wt "$d" start US-050
  expect_rc 1 "start US-050 (a file in docs/stories/archive is no packet)"
  wt "$d" start US-102
  expect_rc 0 "start US-102 (a bundle file named like a packet)"
  wt "$d" start US-008
  expect_rc 0 "start US-008 (epic folder with non-ASCII letters)"
  expect_out "branch: story/E08-US-008-login" "start US-008"
}

# --- scripts/deviations.sh (US-032) ------------------------------------------------------

mk_wp() {  # $1 = path; the workpad body comes from stdin
  [ -d "${1%/*}" ] || mkdir -p "${1%/*}"
  stdin_to "$1"
}
dv() {  # $1 = fixture, rest = deviations.sh arguments
  local d="$1"; shift
  run bash "$d/scripts/deviations.sh" "$@"
}
expect_eq() {  # $1 = expected output, $2 = what was run
  [ "$OUT" = "$1" ] || case_fail "$2: output differs. expected: $(printf '%s' "$1" | tr '\n' '~') got: $(printf '%s' "$OUT" | tr '\n' '~')"
}

# Four workpad locations, an epic story ID in front, and every field, exactly.
case_deviations_locations_and_fields() {
  local d s; new_fixture d; s="$d/docs/stories"
  mk_wp "$s/US-001-alpha.workpad.md" <<'X'
# US-001 Workpad
## Deviations
### D1 — Plain title  (status: ratified)
- Planned: a
- Crosses invariant: the file list
- Why: b
X
  mk_wp "$s/US-002-beta/workpad.md" <<'X'
## Deviations
### D1 — Beta one (status: open)
- Crosses invariant: an API
### D2 — Beta two (status: ratified)
- Crosses invariant: a dependency
X
  mk_wp "$s/epics/E07-auth/US-007-login.workpad.md" <<'X'
### D1 — Epic flat (status: open)
- Crosses invariant: epic flat text
X
  mk_wp "$s/epics/E07-auth/US-008-x/workpad.md" <<'X'
### D1 — Epic bundle (status: ratified)
- Crosses invariant: epic bundle text
X
  mk_wp "$s/epics/E08-pay/US-007-pay.workpad.md" <<'X'
### D1 — Same ID, other epic (status: open)
- Crosses invariant: other epic text
X
  mk_wp "$s/epics/E08-pay/US-009-notes/notes.md" <<'X'
### D1 — Not a workpad (status: open)
X
  mk_wp "$s/US-003-gamma.md" <<'X'
### D1 — A packet, not a workpad (status: open)
X
  dv "$d"
  expect_rc 0 "deviations.sh"
  expect_eq "US-001 D1 ratified | Plain title | invariant: the file list | docs/stories/US-001-alpha.workpad.md
US-002 D1 open | Beta one | invariant: an API | docs/stories/US-002-beta/workpad.md
US-002 D2 ratified | Beta two | invariant: a dependency | docs/stories/US-002-beta/workpad.md
E07-US-007 D1 open | Epic flat | invariant: epic flat text | docs/stories/epics/E07-auth/US-007-login.workpad.md
E07-US-008 D1 ratified | Epic bundle | invariant: epic bundle text | docs/stories/epics/E07-auth/US-008-x/workpad.md
E08-US-007 D1 open | Same ID, other epic | invariant: other epic text | docs/stories/epics/E08-pay/US-007-pay.workpad.md
entries: 6, open: 3, unknown: 0" "deviations.sh"
}

# Template entries in HTML comments and fences are not entries.
case_deviations_skip_comments_and_fences() {
  local d; new_fixture d
  mk_wp "$d/docs/stories/US-001-a.workpad.md" <<'X'
## Deviations
None.
<!-- Template for each entry:
### D1 — <short title>  (status: open | ratified)
- Crosses invariant: <which>
-->
<!-- one line ### D2 — hidden (status: open) -->
text <!-- inline opener
### D3 — hidden in a multi-line comment (status: open)
--> text after the closer
```md
### D4 — in a backtick fence (status: open)
```
~~~
### D5 — in a tilde fence (status: open)
```
### D5b — still in the tilde fence (status: open)
~~~
### D6 — shows `<!--` in the title (status: open)
- Crosses invariant: real six
<!--
```
-->
### D7 — after a comment that holds a fence marker (status: ratified)
```
<!--
```
### D8 — after a fence that holds a comment opener (status: open)
### D9 — Title before a comment <!-- a note --> (status: open)
X
  dv "$d"
  expect_rc 0 "deviations.sh"
  expect_eq $'US-001 D6 open | shows `<!--` in the title | invariant: real six | docs/stories/US-001-a.workpad.md
US-001 D7 ratified | after a comment that holds a fence marker | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D8 open | after a fence that holds a comment opener | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D9 open | Title before a comment | invariant: (missing) | docs/stories/US-001-a.workpad.md
entries: 4, open: 3, unknown: 0' "deviations.sh"
}

# Spacing, text after the status, separators, odd titles, CRLF.
case_deviations_heading_forms() {
  local d f; new_fixture d; f="$d/docs/stories/US-001-a.workpad.md"
  mk_wp "$f" <<'X'
### D1 — Spaces before status      (status: ratified)
- Crosses invariant: one
### D2 — Text after (status: ratified) — last occurrence
- Crosses invariant: two
### D3 — Title with `code`, a - dash, and (parens) (status: open)
- Crosses invariant: three
### D4 - Ascii hyphen separator (status: open)
- Crosses invariant: four
### D5 — The status says (status: ratified — resolved via `US-019`, see D1)
- Crosses invariant: five
### D10 — Two digits (status: open)
- Crosses invariant: ten
### D6 — Title says (status: open) before the real one (status: ratified)
- Crosses invariant: six
#### D11 — Wrong heading level (status: open)
### Dx — Not a deviation id (status: open)
X
  to_crlf "$f"
  dv "$d"
  expect_rc 0 "deviations.sh on CRLF"
  expect_eq $'US-001 D1 ratified | Spaces before status | invariant: one | docs/stories/US-001-a.workpad.md
US-001 D2 ratified | Text after | invariant: two | docs/stories/US-001-a.workpad.md
US-001 D3 open | Title with `code`, a - dash, and (parens) | invariant: three | docs/stories/US-001-a.workpad.md
US-001 D4 open | Ascii hyphen separator | invariant: four | docs/stories/US-001-a.workpad.md
US-001 D5 ratified | The status says | invariant: five | docs/stories/US-001-a.workpad.md
US-001 D10 open | Two digits | invariant: ten | docs/stories/US-001-a.workpad.md
US-001 D6 unknown | Title says | invariant: six | docs/stories/US-001-a.workpad.md
deviations: warning: docs/stories/US-001-a.workpad.md: heading not read as an entry (it must read ### D<n> - title (status: open or ratified)): #### D11 — Wrong heading level (status: open)
entries: 7, open: 3, unknown: 1, warnings: 1' "deviations.sh on CRLF"
}

# A field that wraps over several lines; a missing field; where a field ends.
case_deviations_wrapped_fields() {
  local d; new_fixture d
  mk_wp "$d/docs/stories/US-001-a.workpad.md" <<'X'
### D1 — Wrapped (status: open)
- Planned: p
- Crosses invariant: first line of the field
  second line, indented
lazy third line
- Why: w
### D2 — Older entry (status: ratified)
- Planned: p
- Why: w
### D3 — Empty field (status: open)
- Crosses invariant:
- Why: w
### D4 — Ends at a blank line (status: open)
- Crosses invariant: four

A stray paragraph.
### D5 — Ends at a heading (status: open)
- Crosses invariant: five
## Notes
- Crosses invariant: not part of D5
### D6 — Second field ignored (status: open)
- Crosses invariant: six
- Crosses invariant: other
### D7 — Bold label (status: open)
- **Crosses invariant:** seven
### D8 — Ends at a numbered item (status: open)
- Crosses invariant: eight
1. a numbered item
### D9 — Ends at a fence (status: open)
- Crosses invariant: nine
```
fenced text
```
text after the fence
### D10 — Other label (status: open)
- Invariant crossed: ten
X
  dv "$d"
  expect_rc 0 "deviations.sh"
  expect_eq 'US-001 D1 open | Wrapped | invariant: first line of the field second line, indented lazy third line | docs/stories/US-001-a.workpad.md
US-001 D2 ratified | Older entry | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D3 open | Empty field | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D4 open | Ends at a blank line | invariant: four | docs/stories/US-001-a.workpad.md
US-001 D5 open | Ends at a heading | invariant: five | docs/stories/US-001-a.workpad.md
US-001 D6 open | Second field ignored | invariant: six | docs/stories/US-001-a.workpad.md
US-001 D7 open | Bold label | invariant: seven | docs/stories/US-001-a.workpad.md
US-001 D8 open | Ends at a numbered item | invariant: eight | docs/stories/US-001-a.workpad.md
US-001 D9 open | Ends at a fence | invariant: nine | docs/stories/US-001-a.workpad.md
US-001 D10 open | Other label | invariant: ten | docs/stories/US-001-a.workpad.md
entries: 10, open: 9, unknown: 0' "deviations.sh"
}

# A status that is missing or neither open nor ratified is unknown, never dropped.
case_deviations_unknown_status() {
  local d; new_fixture d
  mk_wp "$d/docs/stories/US-001-a.workpad.md" <<'X'
### D1 — No status at all
### D2 — Placeholder outside a comment  (status: open | ratified)
### D3 — Odd word (status: pending)
### D4 — Empty (status: )
### D5 — Upper case (status: OPEN)
### D6 — Open plus text (status: open — waiting on review)
### D7 — Longer word (status: openly)
### D8 — Hyphenated (status: open-ended)
### D9 — Spaced (status : ratified)
X
  dv "$d"
  expect_rc 0 "deviations.sh"
  expect_eq 'US-001 D1 unknown | No status at all | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D2 unknown | Placeholder outside a comment | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D3 unknown | Odd word | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D4 unknown | Empty | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D5 open | Upper case | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D6 open | Open plus text | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D7 unknown | Longer word | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D8 unknown | Hyphenated | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D9 ratified | Spaced | invariant: (missing) | docs/stories/US-001-a.workpad.md
entries: 9, open: 2, unknown: 6' "deviations.sh"
}

# Shared by the filter cases: the same ID in several places, and IDs that share a prefix.
mk_dv_filters() {
  local d s; new_fixture d; s="$d/docs/stories"
  mk_wp "$s/US-031-big.workpad.md" <<'X'
### D1 — Thirty-one (status: ratified)
- Crosses invariant: Public contracts
X
  mk_wp "$s/US-003-small.workpad.md" <<'X'
### D1 — Three (status: open)
- Crosses invariant: the file list
X
  mk_wp "$s/US-007-root.workpad.md" <<'X'
### D1 — Root seven (status: open)
- Crosses invariant: a [INVARIANT] marker
### D2 — Root seven again (status: ratified)
- Crosses invariant: the public API
X
  mk_wp "$s/epics/E07-x/US-007-a.workpad.md" <<'X'
### D1 — E07 seven (status: open)
- Crosses invariant: a dependency
X
  mk_wp "$s/epics/E08-y/US-007-b/workpad.md" <<'X'
### D1 — E08 seven (status: ratified)
X
  printf '%s\n' "$d"
}

case_deviations_filter_status() {
  local d; d="$(mk_dv_filters)"
  dv "$d" --status open
  expect_rc 0 "--status open"
  expect_eq "US-003 D1 open | Three | invariant: the file list | docs/stories/US-003-small.workpad.md
US-007 D1 open | Root seven | invariant: a [INVARIANT] marker | docs/stories/US-007-root.workpad.md
E07-US-007 D1 open | E07 seven | invariant: a dependency | docs/stories/epics/E07-x/US-007-a.workpad.md
entries: 3, open: 3, unknown: 0" "--status open"
  dv "$d" --status ratified
  expect_rc 0 "--status ratified"
  expect_out "entries: 3, open: 0" "--status ratified"
  expect_out "US-031 D1 ratified" "--status ratified"
  ! grep -qF ' open |' <<< "$OUT" || case_fail "--status ratified listed an open entry"
}

case_deviations_filter_story() {
  local d n; d="$(mk_dv_filters)"
  dv "$d" --story US-03
  expect_rc 0 "--story US-03"
  expect_out "no entry matches" "--story US-03 (a prefix of US-031 and US-003, not equal to either)"
  dv "$d" --story US-031
  expect_out "entries: 1, open: 0" "--story US-031"
  expect_out "US-031 D1" "--story US-031"
  dv "$d" --story US-007
  expect_rc 0 "--story US-007"
  expect_out "entries: 4, open: 2" "--story US-007 matches that ID in every epic"
  dv "$d" --story E07-US-007
  expect_eq "E07-US-007 D1 open | E07 seven | invariant: a dependency | docs/stories/epics/E07-x/US-007-a.workpad.md
entries: 1, open: 1, unknown: 0" "--story E07-US-007"
  dv "$d" --story E08-us-007
  expect_out "E08-US-007 D1 ratified" "--story E08-us-007 (ID case ignored)"
  expect_out "entries: 1, open: 0" "--story E08-us-007"
  # The epic is an uppercase E only, the shape of every epic folder.
  dv "$d" --story e08-US-007
  expect_rc 2 "--story e08-US-007 (lowercase epic)"
  expect_out "must look like US-007 or E07-US-007" "--story e08-US-007 (the ID-shape message)"
  dv "$d" --story E09-US-007
  expect_out "no entry matches" "--story E09-US-007"
  n="$(grep -c '^US-007 ' <<< "$OUT" || true)"
  [ "$n" -eq 0 ] || case_fail "--story E09-US-007 listed a root entry"
}

case_deviations_filter_invariant() {
  local d; d="$(mk_dv_filters)"
  dv "$d" --invariant PUBLIC
  expect_rc 0 "--invariant PUBLIC"
  expect_out "US-031 D1" "--invariant PUBLIC (case ignored)"
  expect_out "US-007 D2" "--invariant PUBLIC"
  expect_out "entries: 2, open: 0" "--invariant PUBLIC"
  dv "$d" --invariant '[invariant]'
  expect_out "entries: 1, open: 1" "--invariant '[invariant]' is plain text"
  expect_out "US-007 D1" "--invariant '[invariant]'"
  dv "$d" --invariant '.*'
  expect_out "no entry matches" "--invariant '.*' is not a pattern"
  dv "$d" --invariant missing
  expect_out "no entry matches" "--invariant never matches a missing field"
  # The filters combine.
  dv "$d" --status open --invariant public
  expect_out "no entry matches" "--status open --invariant public"
  dv "$d" --status ratified --invariant public --story US-007
  expect_eq "US-007 D2 ratified | Root seven again | invariant: the public API | docs/stories/US-007-root.workpad.md
entries: 1, open: 0, unknown: 0" "--status ratified --invariant public --story US-007"
  dv "$d" --story US-007 --status open
  expect_out "entries: 2, open: 2" "--story US-007 --status open"
}

case_deviations_usage_and_help() {
  local d a args; d="$(mk_dv_filters)"
  for a in "--bogus" "--status" "--status closed" "--story" "--story bad" "--story E07" \
           "--invariant" "stray" "--status open --status ratified" \
           "--story US-007 --story US-008" "--invariant a --invariant b"; do
    read -r -a args <<< "$a"
    dv "$d" "${args[@]}"
    expect_rc 2 "deviations.sh $a"
    expect_out "Usage:" "deviations.sh $a"
  done
  dv "$d" --invariant ""
  expect_rc 2 "--invariant with an empty value"
  dv "$d" --story ""
  expect_rc 2 "--story with an empty value"
  dv "$d" -h
  expect_rc 0 "-h"
  expect_out "Usage:" "-h"
  expect_out "current tree" "-h says the log covers only the current tree"
  expect_out "its own branch" "-h says where an unlanded story's deviations are"
  dv "$d" --help
  expect_rc 0 "--help"
  expect_out "current tree" "--help"
  # -h after a valid option.
  dv "$d" --status open -h
  expect_rc 0 "--status open -h"
}

case_deviations_empty() {
  local d; new_fixture d
  dv "$d"
  expect_rc 0 "no workpad at all"
  expect_out "no workpad" "no workpad at all"
  rm -rf "$d/docs/stories"
  dv "$d"
  expect_rc 0 "no docs/stories"
  expect_out "no workpad" "no docs/stories"
  mk_wp "$d/docs/stories/US-001-a.workpad.md" <<'X'
## Deviations

None.
<!-- ### D1 — template (status: open | ratified) -->
X
  dv "$d"
  expect_rc 0 "a workpad without entries"
  expect_out "no entry matches" "a workpad without entries"
  dv "$d" --status open
  expect_rc 0 "--status open, no entries"
  expect_out "no entry matches" "--status open, no entries"
}

# Nothing is written: not in the tree, not in the temp directory.
case_deviations_read_only() {
  local d t before after; d="$(mk_dv_filters)"; t="$(mktemp -d "$WORK/tmp.XXXXXX")"
  git -C "$d" add -A
  gcommit "$d" fixture
  before="$(cd "$d" && find . -path ./.git -prune -o -type f -print | sort | xargs cksum)"
  run env TMPDIR="$t" TMP="$t" TEMP="$t" bash "$d/scripts/deviations.sh"
  expect_rc 0 "deviations.sh"
  run env TMPDIR="$t" TMP="$t" TEMP="$t" bash "$d/scripts/deviations.sh" --status open --story US-007 --invariant a
  expect_rc 0 "deviations.sh with filters"
  run env TMPDIR="$t" TMP="$t" TEMP="$t" bash "$d/scripts/deviations.sh" --bogus
  expect_rc 2 "deviations.sh --bogus"
  after="$(cd "$d" && find . -path ./.git -prune -o -type f -print | sort | xargs cksum)"
  [ "$before" = "$after" ] || case_fail "the working tree changed"
  [ -z "$(git -C "$d" status --porcelain)" ] || case_fail "git status is not clean after a run"
  [ -z "$(find "$t" -mindepth 1)" ] || case_fail "the temp directory holds: $(find "$t" -mindepth 1 | tr '\n' ' ')"
}

# Fence shapes (CommonMark): a list item opens one, inline code does not, and
# only a run of the same character at least as long closes it.
case_deviations_fence_shapes() {
  local d; new_fixture d
  mk_wp "$d/docs/stories/US-001-a.workpad.md" <<'X'
- ```sh
  echo hi
  ```
### D1 — after a fence opened on a list item (status: open)
```npm test``` was run.
### D2 — after inline code at the start of a line (status: open)
````
```
````
### D3 — after four backticks around three (status: open)
~~~~
~~~
~~~~
### D4 — after four tildes around three (status: open)
````md
```
### D5 — a sample in a nested fence (status: open)
```
````
### D6 — after the nested fence (status: ratified)
~~~
```
### D7 — a backtick run does not close a tilde fence (status: open)
~~~
### D8 — the last one (status: open)
```
```js
### D9 — a line with an info string does not close (status: open)
```
### D10 — after the fence (status: open)
X
  dv "$d"
  expect_rc 0 "deviations.sh"
  expect_eq "US-001 D1 open | after a fence opened on a list item | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D2 open | after inline code at the start of a line | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D3 open | after four backticks around three | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D4 open | after four tildes around three | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D6 ratified | after the nested fence | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D8 open | the last one | invariant: (missing) | docs/stories/US-001-a.workpad.md
US-001 D10 open | after the fence | invariant: (missing) | docs/stories/US-001-a.workpad.md
entries: 7, open: 6, unknown: 0" "deviations.sh"
}

# A deviation that is not read is a warning on stderr, never a silent drop.
case_deviations_warn_unread() {
  local d s o; new_fixture d; s="$d/docs/stories"
  mk_wp "$s/US-001-bold.workpad.md" <<'X'
## Deviations

**D1 (status: ratified).** The old bold form.

## Notes
X
  mk_wp "$s/US-002-none.workpad.md" <<'X'
## Deviations

None.

## Notes
D1 and status: here are outside the section.
X
  mk_wp "$s/US-003-none-yet.workpad.md" <<'X'
## Deviations
None yet.
X
  mk_wp "$s/US-004-paren.workpad.md" <<'X'
## Deviations
(none)
<!-- ### D1 — template (status: open | ratified) -->
X
  mk_wp "$s/US-005-mixed.workpad.md" <<'X'
## Deviations
### D1 — read (status: open)
#### D2 — one level too deep (status: open)
### **D4** — bold id (status: open)
### Deviation 7 — spelled out (status: open)
X
  mk_wp "$s/US-006-fine.workpad.md" <<'X'
## Deviations
### D1 — read (status: ratified)
X
  mk_wp "$s/US-007-number-only.workpad.md" <<'X'
## Deviations
D3 was agreed in chat.
X
  mk_wp "$s/US-008-status-only.workpad.md" <<'X'
## Deviations
Open, see notes. status: open
X
  dv "$d"
  expect_rc 0 "deviations.sh"
  expect_out "US-001-bold.workpad.md: deviation not read as an entry" "the bold form warns"
  expect_out "US-007-number-only.workpad.md: ## Deviations mentions" "a D<n> alone warns"
  expect_out "US-008-status-only.workpad.md: ## Deviations mentions" "status: alone warns"
  expect_out "US-005-mixed.workpad.md: heading not read as an entry" "lookalike headings warn"
  expect_out "#### D2 — one level too deep" "the heading text is shown"
  expect_out "### **D4**" "bold id"
  expect_out "### Deviation 7" "spelled out"
  for o in US-002-none US-003-none-yet US-004-paren US-006-fine; do
    ! grep -qF "warning: docs/stories/$o" <<< "$OUT" || case_fail "$o warned"
  done
  expect_out "entries: 2, open: 1, unknown: 0, warnings: 6" "the summary counts the warnings"
  # Entries on stdout, warnings on stderr.
  OUT="$(bash "$d/scripts/deviations.sh" 2>/dev/null)"
  ! grep -qF "warning:" <<< "$OUT" || case_fail "a warning went to stdout"
  expect_out "entries: 2, open: 1, unknown: 0, warnings: 6" "stdout still says there were warnings"
  # Filters that match nothing still show the warnings of the workpad the story filter selects.
  dv "$d" --story US-001
  expect_out "no entry matches" "--story US-001"
  expect_out "US-001-bold.workpad.md: deviation not read as an entry" "--story US-001 keeps its warning"
  expect_out "(warnings: 1)" "--story US-001 counts its warning"
  ! grep -qF "US-005-mixed" <<< "$OUT" || case_fail "--story US-001 showed the warning of another story"
  dv "$d" --status ratified --story US-005
  expect_out "no entry matches" "--status ratified --story US-005"
  expect_out "US-005-mixed.workpad.md: heading not read" "--status ratified --story US-005 keeps the warning"
  dv "$d" --story US-002
  ! grep -qF "warning:" <<< "$OUT" || case_fail "--story US-002 warned"
}

# A workpad that ends inside a comment or a fence warns, and does not leak into the next one.
case_deviations_warn_unclosed_and_reset() {
  local d s; new_fixture d; s="$d/docs/stories"
  mk_wp "$s/US-001-a.workpad.md" <<'X'
### D1 — before the comment (status: open)
<!-- never closed
### D2 — hidden (status: open)
X
  mk_wp "$s/US-002-b.workpad.md" <<'X'
### D1 — read although the file before ended in a comment (status: open)
```
never closed
### D2 — hidden (status: open)
X
  mk_wp "$s/US-003-c.workpad.md" <<'X'
### D1 — read although the file before ended in a fence (status: ratified)
X
  dv "$d"
  expect_rc 0 "deviations.sh"
  expect_out "US-001 D1 open | before the comment" "US-001"
  expect_out "US-002 D1 open | read although the file before ended in a comment" "US-002"
  expect_out "US-003 D1 ratified | read although the file before ended in a fence" "US-003"
  expect_out "US-001-a.workpad.md: ends inside an open HTML comment" "US-001 warns"
  expect_out "US-002-b.workpad.md: ends inside an open code fence" "US-002 warns"
  expect_out "entries: 3, open: 2, unknown: 0, warnings: 2" "summary"
  ! grep -qF "D2 open" <<< "$OUT" || case_fail "a hidden entry was listed"
}

# An unreadable entry warns even when its section holds a readable one, once.
case_deviations_warn_in_section() {
  local d n; new_fixture d
  mk_wp "$d/docs/stories/US-001-a.workpad.md" <<'X'
## Deviations
### D1 - real (status: open)
**D2 (status: open).** dropped?
- D3 (status: open) dropped?
 ### D4 - one space (status: open)
###D5 - no space (status: open)
D6 was only mentioned, with no status here
1. D8 (status: open) numbered
### D7 - read again (status: ratified)
X
  mk_wp "$d/docs/stories/US-002-b.workpad.md" <<'X'
## Deviations
**D1 (status: open).** the only one, unread
X
  mk_wp "$d/docs/stories/US-003-c.workpad.md" <<'X'
## Deviations
#### D1 (status: open) too deep, the only one
X
  mk_wp "$d/docs/stories/US-004-d.workpad.md" <<'X'
## Notes
**D1 (status: open).** outside any Deviations section
X
  mk_wp "$d/docs/stories/US-005-e.workpad.md" <<'X'
## Deviations
**D1 (status: open).** unread
## Notes
text
## Deviations
D2 was agreed, nothing else.
X
  dv "$d"
  expect_rc 0 "deviations.sh"
  n="$(grep -c 'US-005-e.workpad.md: ' <<< "$OUT" || true)"
  [ "$n" -eq 2 ] || case_fail "US-005 gave $n warnings, expected 2 (one per section)"
  expect_out "US-001 D1 open | real" "D1 is listed"
  expect_out "US-001 D7 ratified | read again" "D7 is listed"
  for n in "**D2 (status: open)" "- D3 (status: open)" "### D4 - one space" "###D5 - no space" "1. D8 (status: open)"; do
    expect_out "US-001-a.workpad.md: deviation not read as an entry" "$n warns"
    expect_out "$n" "$n warns with its text"
  done
  ! grep -qF "D6 was only" <<< "$OUT" || case_fail "a plain mention warned"
  n="$(grep -c 'US-001-a.workpad.md: ' <<< "$OUT" || true)"
  [ "$n" -eq 5 ] || case_fail "US-001 gave $n warnings, expected 5"
  n="$(grep -c 'US-002-b.workpad.md: ' <<< "$OUT" || true)"
  [ "$n" -eq 1 ] || case_fail "US-002 gave $n warnings, expected exactly 1 (no second warning for the section)"
  n="$(grep -c 'US-003-c.workpad.md: ' <<< "$OUT" || true)"
  [ "$n" -eq 1 ] || case_fail "US-003 gave $n warnings, expected exactly 1"
  ! grep -qF "US-004-d" <<< "$OUT" || case_fail "a line outside the Deviations section warned"
  expect_out "entries: 2, open: 1, unknown: 0, warnings: 9" "summary"
}

# One awk for all workpads, however many there are.
case_deviations_single_awk() {
  local d i n bin real log; new_fixture d; bin="$d.bin"; log="$d.awk.log"
  for i in 1 2 3 4 5 6 7 8; do
    mk_wp "$d/docs/stories/US-00$i-x.workpad.md" <<'X'
### D1 — One (status: open)
- Crosses invariant: a
X
    mk_wp "$d/docs/stories/epics/E01-e/US-00$i-y/workpad.md" <<'X'
### D1 — Two (status: ratified)
X
  done
  real="$(command -v awk)"
  mkdir -p "$bin"
  printf '#!/bin/sh\necho call >> "%s"\nexec "%s" "$@"\n' "$log" "$real" > "$bin/awk"
  chmod +x "$bin/awk"
  : > "$log"
  run env PATH="$bin:$PATH" bash "$d/scripts/deviations.sh"
  expect_rc 0 "deviations.sh with an awk shim"
  expect_out "entries: 16, open: 8" "deviations.sh with an awk shim"
  n="$(wc -l < "$log" | tr -d ' ')"
  [ "$n" -eq 1 ] || case_fail "awk ran $n times for 16 workpads, expected once"
}

# --- US-072: harness-doctor.sh, a read-only health check of an install ------------

# Every caller runs it in a $( ), which keeps the cd to itself: no ( ) fork of
# its own (US-092).
tree_sums() {  # $1 = folder; one checksum line per file outside .git
  cd "$1" && find . -path ./.git -prune -o -type f -print | LC_ALL=C sort | xargs cksum
}

case_doctor_clean_install() {
  local d; new_fixture d
  run bash "$d/scripts/harness-doctor.sh"
  expect_rc 0 "harness-doctor.sh on a fresh copy"
  expect_out "harness-doctor: no problems found." "harness-doctor.sh on a fresh copy"
  expect_out "note: managed files were not compared with the harness" "harness-doctor.sh on a fresh copy"
  expect_no_out "problem:" "harness-doctor.sh on a fresh copy"
  # A real consumer install lacks this repo's optional folders (docs/stories/epics/).
  local t; new_repo t
  run bash "$d/scripts/install-harness.sh" --directory "$t" --yes
  expect_rc 0 "install-harness.sh --yes (consumer for the doctor)"
  run bash "$t/scripts/harness-doctor.sh"
  expect_rc 0 "harness-doctor.sh on a fresh consumer install"
  expect_no_out "problem:" "harness-doctor.sh on a fresh consumer install"
}

case_doctor_lists_problems() {
  local d before after bt=$'\x60'; new_fixture d
  printf 'echo hi\r\n' > "$d/.harness/integration"  # no shebang, no mode: not executable; CRLF
  printf '# US-101 A\n\n## Status\n\ntodo\n\n## Validation\n\n| Release | %sbash scripts/validate.sh e2e%s |\n' "$bt" "$bt" > "$d/docs/stories/US-101-a.md"
  printf '# US-102 B\n\n## Status\n\ndone\n\n## Validation\n\n| Release | %sbash scripts/validate.sh platform%s |\n' "$bt" "$bt" > "$d/docs/stories/US-102-b.md"
  printf '# US-103 Workpad\n' > "$d/docs/stories/US-103-gone.workpad.md"
  mkdir -p "$d/docs/stories/US-104-hr"
  printf '# US-104 Workpad\n' > "$d/docs/stories/US-104-hr/workpad.md"
  printf '\nRun %sscripts/gone.sh%s, read %sreferences/none.md%s, not %sdocs/stories/<ID>.md%s or %s.harness/deviation-scan%s.\n' \
    "$bt" "$bt" "$bt" "$bt" "$bt" "$bt" "$bt" "$bt" \
    >> "$d/.claude/skills/harness-scout/SKILL.md"
  before="$(tree_sums "$d")"
  run bash "$d/scripts/harness-doctor.sh"
  expect_rc 1 "harness-doctor.sh with problems"
  expect_out "problem: .harness/integration is not executable" "harness-doctor.sh with problems"
  expect_out "problem: .harness/integration has CRLF line endings" "harness-doctor.sh with problems"
  expect_out "problem: docs/stories/US-101-a.md expects 'validate.sh e2e' as proof, but .harness/e2e does not exist" "harness-doctor.sh with problems"
  expect_no_out "validate.sh platform" "harness-doctor.sh with problems (a done story)"
  expect_out "problem: docs/stories/US-103-gone.workpad.md has no story packet" "harness-doctor.sh with problems"
  expect_out "problem: docs/stories/US-104-hr/workpad.md has no story packet" "harness-doctor.sh with problems"
  expect_out "names 'scripts/gone.sh', which does not exist" "harness-doctor.sh with problems"
  expect_out "names 'references/none.md', which does not exist" "harness-doctor.sh with problems"
  expect_no_out "<ID>" "harness-doctor.sh with problems (a placeholder)"
  expect_no_out "deviation-scan'" "harness-doctor.sh with problems (an opt-in hook)"
  expect_out "harness-doctor: 7 problem(s) found." "harness-doctor.sh with problems"
  after="$(tree_sums "$d")"
  [ "$before" = "$after" ] || case_fail "harness-doctor.sh changed the working tree"
}

case_doctor_optin_by_structure() {
  local d bt=$'\x60'; new_fixture d
  # The installer ships no .harness/ file without an extension, so such a file
  # is one a project writes (a rung hook or a one-line setting).
  awk '/^MANIFEST=\(\)$/ {m = 1} m && /^EOF$/ {exit} m {t = $0; sub(/^[^:]*:/, "", t); if (t ~ /^\.harness\/[^.]*$/) print "extensionless: " t}' \
    "$d/scripts/install-harness.sh" > "$d/shipped.out"
  [ -s "$d/shipped.out" ] && case_fail "install-harness.sh ships $(cat "$d/shipped.out")"
  grep -q '^\.harness/README\.md$' "$d/scripts/install-harness.sh" || case_fail "the manifest no longer lists .harness/README.md"
  rm "$d/.harness/README.md"
  printf '\nRead %s.harness/new-flag%s, %s.harness/README.md%s and %s.harness/hooks/new-flag%s.\n' "$bt" "$bt" "$bt" "$bt" "$bt" "$bt" \
    >> "$d/.claude/skills/harness-scout/SKILL.md"
  run bash "$d/scripts/harness-doctor.sh"
  expect_rc 1 "harness-doctor.sh (opt-in setting, missing shipped file)"
  expect_no_out "names '.harness/new-flag'" "harness-doctor.sh (a .harness/ setting with no .example)"
  expect_out "names '.harness/README.md', which does not exist" "harness-doctor.sh (a missing shipped .harness/ file)"
  expect_out "names '.harness/hooks/new-flag', which does not exist" "harness-doctor.sh (a file in a .harness/ subfolder)"
  expect_out "harness-doctor: 2 problem(s) found." "harness-doctor.sh (opt-in setting, missing shipped file)"
}

# A rung hook whose only command prints a skip line is an opt-out: the doctor
# names it as information. The copied .harness/quick prints in-rung skip: lines
# among real commands, so it is not one; nor is a missing hook or an .example.
case_doctor_reports_optout_rungs() {
  local d; new_fixture d
  printf '#!/usr/bin/env bash\n# e2e: opted out.\nset -euo pipefail\ntrap '\''echo fail'\'' ERR\n\n  echo "skip: no browser UI"\n' > "$d/.harness/e2e"
  printf '#!/bin/sh\nprintf '\''skip\\n'\''\nexit 0\n' > "$d/.harness/platform"
  printf '#!/usr/bin/env bash\ncommand -v make >/dev/null || { echo "skip: make not installed"; exit 0; }\nmake check\n' > "$d/.harness/release"
  chmod +x "$d/.harness/e2e" "$d/.harness/platform" "$d/.harness/release"
  rm -f "$d/.harness/integration"
  run bash "$d/scripts/harness-doctor.sh"
  expect_rc 0 "harness-doctor.sh (opted-out rungs)"
  expect_out "opt-out: rung 'e2e' (.harness/e2e): no browser UI" "harness-doctor.sh (an echo opt-out)"
  expect_out "opt-out: rung 'platform' (.harness/platform): no reason" "harness-doctor.sh (a bare printf skip)"
  expect_no_out "opt-out: rung 'release'" "harness-doctor.sh (a hook with real commands)"
  expect_no_out "opt-out: rung 'quick'" "harness-doctor.sh (this repository's quick hook)"
  expect_no_out "opt-out: rung 'integration'" "harness-doctor.sh (a missing hook)"
  expect_no_out ".example" "harness-doctor.sh (an .example file)"
  expect_out "harness-doctor: no problems found." "harness-doctor.sh (opted-out rungs)"
}

# The doctor reads a hook; validate.sh runs it. On each shape both must give
# the same verdict: an opt-out with the same reason, or none. Column one is that
# verdict ("-" for none); "miss:<reason>" marks a shape the doctor leaves out on
# purpose (validate.sh opts out with <reason>), as a false opt-out line is worse
# than a missed one.
case_doctor_optout_matches_validate() {
  local d i exp body doc val bad="" rows=() hdr=$'#!/usr/bin/env bash\n'
  rows+=("no ui" 'echo "skip: no ui"')
  rows+=("-" 'echo "skip: no ui"; exit 3')
  rows+=("-" 'echo "skip: x" >/dev/null')
  rows+=("x" 'echo "skip: x"; exit 0')
  rows+=("x" 'echo "skip: x" && exit 0')
  rows+=("x" 'echo "skip: x"  # opted out')
  rows+=("x" 'echo "skip: x" >&2')
  rows+=("no ui" "printf 'skip: %s\\n' \"no ui\"")
  rows+=("it's" "echo 'skip: it'\\''s'")
  rows+=("x" 'exec echo "skip: x"')
  rows+=("x" "printf '%s\\n' \"skip: x\"")
  rows+=("x" $'echo "skip: x"\nexit 0  # opted out')
  rows+=("x" 'echo -n "skip: x"')
  rows+=("x" $':\necho "skip: x"')
  rows+=("x" 'echo "  skip: x"')
  rows+=("x" $'set -euo pipefail\ntrap \'echo "e2e: FAIL" >&2\' ERR\n# opted out\necho "skip: x"')
  rows+=("no reason" 'echo skip')
  rows+=("no reason" "printf 'skip\\n'")
  rows+=("-" 'echo "skipped"')
  rows+=("-" $'echo "skip: a"\necho "b"')
  rows+=("-" $'set -x\necho "skip: x"')
  rows+=("-" $'trap \'echo bye\' EXIT\necho "skip: x"')
  rows+=("-" $'exit 0\necho "skip: x"')
  rows+=("-" $'if [ -n "${NO_SUCH_SETTING:-}" ]; then echo "skip: x"; exit 0; fi\necho "ran the checks"')
  rows+=("miss:x" $'cat <<EOF\nskip: x\nEOF')
  rows+=("miss:x" 'echo "skip: x" | cat')
  rows+=("miss:x" "r=x; echo \"skip: \$r\"")
  new_fixture d
  for ((i = 0; i < ${#rows[@]}; i += 2)); do
    exp="${rows[i]}" body="${rows[i+1]}"
    printf '%s%s\n' "$hdr" "$body" > "$d/.harness/e2e"
    chmod +x "$d/.harness/e2e"
    run bash "$d/scripts/harness-doctor.sh"
    doc="-"
    case "$OUT" in *"opt-out: rung 'e2e' (.harness/e2e): "*) doc="${OUT#*"opt-out: rung 'e2e' (.harness/e2e): "}"; doc="${doc%%$'\n'*}" ;; esac
    run bash "$d/scripts/validate.sh" e2e
    val="-"
    case "$OUT" in
      *"opted out by its hook, with no reason"*) val="no reason" ;;
      *"skip: rung 'e2e' opted out by its hook: "*) val="${OUT#*"opted out by its hook: "}"; val="${val%%$'\n'*}" ;;
    esac
    case "$exp" in
      miss:*) [ "$doc" = "-" ] && [ "$val" = "${exp#miss:}" ] \
        || bad+="hook [$body]: expected the doctor silent and validate.sh '${exp#miss:}', got doctor '$doc', validate.sh '$val'; " ;;
      *) [ "$doc" = "$exp" ] && [ "$val" = "$exp" ] \
        || bad+="hook [$body]: expected '$exp' from both, got doctor '$doc', validate.sh '$val'; " ;;
    esac
  done
  [ -z "$bad" ] || case_fail "$bad"
}

# Each extensionless .harness/<name> a shipped skill names in backticks, one
# per line, that .harness/README.md does not name as .harness/<name>. The
# doctor skips such paths as opt-in, so a typo in a skill is caught here.
undocumented_optin_names() {
  local dir="$1" f files=()
  for f in "$dir"/.claude/skills/*/SKILL.md "$dir"/.claude/skills/*/references/*.md; do
    [ -f "$f" ] && files+=("$f")
  done
  awk -v readme="$dir/.harness/README.md" '
    BEGIN { while ((getline l < readme) > 0) doc = doc "\n" l }
    { line = $0
      while (match(line, /`\.harness\/[A-Za-z0-9_-]+`/)) {
        tok = substr(line, RSTART + 1, RLENGTH - 2)
        line = substr(line, RSTART + RLENGTH)
        if (!seen[tok]++ && !named(tok)) print tok
      }
    }
    # tok as a whole name: not the start of a longer one (.harness/quick.example).
    function named(tok,   rest, i) {
      rest = doc
      while ((i = index(rest, tok)) > 0) {
        rest = substr(rest, i + length(tok))
        if (rest !~ /^[A-Za-z0-9_.-]/) return 1
      }
      return 0
    }
  ' "${files[@]}"
}

case_optin_settings_documented() {
  local d out bt=$'\x60'; new_fixture d
  out="$(undocumented_optin_names "$d")"
  [ -z "$out" ] || case_fail "a shipped skill names a .harness/ file that .harness/README.md does not: $out"
  printf '\nRead %s.harness/git-mdoe%s and %s.harness/git-mod%s.\n' "$bt" "$bt" "$bt" "$bt" >> "$d/.claude/skills/harness-scout/SKILL.md"
  out="$(undocumented_optin_names "$d")"
  case "$out" in *".harness/git-mdoe"*) ;; *) case_fail "a typo .harness/git-mdoe in a skill was not reported (got: $out)" ;; esac
  # A prefix of a documented name (.harness/git-mode) is still a typo.
  case "$out" in *".harness/git-mod"[!e]*|*".harness/git-mod") ;; *) case_fail "a typo .harness/git-mod (a prefix of a documented name) was not reported (got: $out)" ;; esac
}

case_doctor_cannot_run() {
  local d; new_fixture d
  run bash "$d/scripts/harness-doctor.sh" --help
  expect_rc 0 "harness-doctor.sh --help"
  expect_out "Usage: bash scripts/harness-doctor.sh" "harness-doctor.sh --help"
  run bash "$d/scripts/harness-doctor.sh" --bogus
  expect_rc 2 "harness-doctor.sh --bogus"
  expect_out "unknown argument '--bogus'" "harness-doctor.sh --bogus"
  run bash "$d/scripts/harness-doctor.sh" --source
  expect_rc 2 "harness-doctor.sh --source"
  expect_out "--source needs a directory" "harness-doctor.sh --source"
  run bash "$d/scripts/harness-doctor.sh" --source "$d/nowhere"
  expect_rc 2 "harness-doctor.sh --source <missing folder>"
  expect_out "is not a directory" "harness-doctor.sh --source <missing folder>"
  run bash "$d/scripts/harness-doctor.sh" --source "$d/docs"
  expect_rc 2 "harness-doctor.sh --source <not a harness>"
  expect_out "has no scripts/install-harness.sh" "harness-doctor.sh --source <not a harness>"
  rm "$d/docs/HARNESS.md"
  run bash "$d/scripts/harness-doctor.sh"
  expect_rc 2 "harness-doctor.sh without an install"
  expect_out "no Harness install in" "harness-doctor.sh without an install"
}

case_doctor_drift_from_source() {
  local before after w
  mk_update_repos
  cp "$D/scripts/harness-doctor.sh" "$T/scripts/"
  printf 'project rule\n' >> "$T/docs/HARNESS.md"
  before="$(tree_sums "$T")"
  run bash "$T/scripts/harness-doctor.sh" --source "$D"
  expect_rc 1 "harness-doctor.sh --source"
  expect_out "problem: docs/HARNESS.md holds edits of this project" "harness-doctor.sh --source"
  expect_out "problem: scripts/README.md is out of date with the harness" "harness-doctor.sh --source"
  expect_out "problem: scripts/validate.sh is out of date with the harness" "harness-doctor.sh --source"
  expect_out "problem: the managed block of CLAUDE.md is out of date" "harness-doctor.sh --source"
  expect_out "problem: docs/old.md is no longer shipped" "harness-doctor.sh --source"
  expect_out "problem: .claude/skills/old/SKILL.md is no longer shipped" "harness-doctor.sh --source"
  expect_no_out "docs/HARNESS.md is out of date" "harness-doctor.sh --source (an edited file is named once)"
  expect_no_out "not a full git clone" "harness-doctor.sh --source"
  after="$(tree_sums "$T")"
  [ "$before" = "$after" ] || case_fail "harness-doctor.sh --source changed the working tree"
  # A relative --source is read from the folder the command runs in; from the
  # repository root the same path names a folder that does not exist.
  w="harness-doctor.sh --source <relative> from a subfolder"
  [ ! -e "$T/../../${D##*/}" ] || case_fail "fixture: ../../${D##*/} exists from the root"
  cd "$T/docs"
  run bash ../scripts/harness-doctor.sh --source "../../${D##*/}"
  expect_rc 1 "$w"
  expect_out "problem: docs/HARNESS.md holds edits of this project" "$w"
  expect_out "problem: scripts/validate.sh is out of date with the harness" "$w"
  # A source folder named - is that folder, not cd's $OLDPWD.
  w="harness-doctor.sh --source - (a folder named -)"
  mkdir "$D.dash"; mv "$D" "$D.dash/-"; cd "$D.dash"
  run bash "$T/scripts/harness-doctor.sh" --source -
  cd "$WORK"; mv "$D.dash/-" "$D"
  expect_rc 1 "$w"
  expect_out "problem: scripts/validate.sh is out of date with the harness" "$w"
  rm "$T/scripts/validate.sh"
  run bash "$T/scripts/harness-doctor.sh" --source "$D"
  expect_rc 1 "harness-doctor.sh --source (a managed file deleted)"
  expect_out "problem: scripts/validate.sh is missing from the install" "harness-doctor.sh --source (a managed file deleted)"
}

# US-073: in a terminal the doctor must not wait on the installer's question.
# script(1) of util-linux opens a pseudo-terminal; the BSD one takes other flags.
case_doctor_in_terminal() {
  local cmd w="harness-doctor.sh --source in a terminal"
  [[ "$(script --version 2>/dev/null)" == *util-linux* ]] \
    || not_applicable "no util-linux script to open a terminal"
  mk_update_repos
  cp "$D/scripts/harness-doctor.sh" "$T/scripts/"
  printf 'project rule\n' >> "$T/docs/HARNESS.md"
  printf -v cmd 'bash %q --source %q' "$T/scripts/harness-doctor.sh" "$D"
  run timeout 60 script -qec "$cmd" /dev/null
  expect_rc 1 "$w"
  expect_no_out "Install Harness v0 into" "$w"
  expect_out "problem: docs/HARNESS.md holds edits of this project" "$w"
}

# --- US-034: remove deletes only the story's own worktree --------------------------

is_windows() { case "$OSTYPE" in msys*|cygwin*) return 0 ;; *) return 1 ;; esac }

# A folder link: an NTFS junction on Windows, a symlink elsewhere. $3 overrides
# the junction's target with a Windows path. Every case that uses this sets
# WT_LINKS_IN, and unlink_all runs when it ends, so that the suite's own cleanup
# never meets a junction.
mk_link() {  # $1 = link, $2 = target folder, $3 = target as a Windows path
  if is_windows; then
    (cd "$(dirname "$1")" && MSYS_NO_PATHCONV=1 cmd.exe /c mklink /J "$(basename "$1")" "${3:-$(cygpath -w "$2")}") >/dev/null
  else
    ln -s "$2" "$1"
  fi
  [ -L "$1" ] || [ -n "${3:-}" ] || case_fail "fixture: $1 is not a link"
}
unlink_all() { find "$WORK/${WT_LINKS_IN##*/}"* -type l -exec rm -f {} + 2>/dev/null || true; }

# mk_wt_repo with ignored folders, US-101 started; prints the repo's path.
mk_started_repo() {
  local d
  tpl_copy_repo started && return 0
  d="$(mk_wt_repo)"
  printf 'node_modules\nvendor/\n.env\n.claude/worktrees/\n' >> "$d/.git/info/exclude"
  # For the git commands that commit on their own (stash, rebase --quit, notes):
  # a CI machine has no global identity.
  git -C "$d" config user.name tests; git -C "$d" config user.email tests@example.invalid
  # No ( ) around the start: case_fail must leave the $( ) of every caller, so a
  # failing start fails the template build or the case instead of being dropped.
  wt "$d" start US-101; expect_rc 0 "start US-101"
  printf '%s\n' "$d"
}
expect_file() {  # $1 = file that must hold "precious", $2 = after what
  REPLY=""
  [ -f "$1" ] && slurp "$1" 2>/dev/null
  [ "$REPLY" = precious ] || case_fail "$2: $1 was deleted or changed"
}

# F1: git worktree remove follows junctions and empties their target.
case_story_worktree_remove_links() {
  local d w x t; d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"; x="$d.ext"
  WT_LINKS_IN="$d"; trap unlink_all EXIT
  mkdir -p "$d/node_modules" "$x/lib" "$x/inner" "$x/gone" "$w/vendor/deep/a b"
  for t in "$d/node_modules" "$x/lib" "$x/inner"; do printf 'precious\n' > "$t/keep.txt"; done
  mk_link "$x/lib/inner" "$x/inner"
  mk_link "$w/node_modules" "$d/node_modules"
  mk_link "$w/vendor/deep/a b/l'ïb & \$x [1]" "$x/lib"
  mk_link "$w/vendor/dangling" "$x/gone"; rmdir "$x/gone"
  mk_link "$w/vendor/loop" "$w"
  wt "$d" remove US-101
  expect_file "$d/node_modules/keep.txt" "remove (top-level link)"
  expect_file "$x/lib/keep.txt" "remove (link deep in an ignored folder)"
  expect_file "$x/inner/keep.txt" "remove (link inside a link's target)"
  [ -L "$x/lib/inner" ] || case_fail "remove: unlinked a link outside the worktree"
  expect_rc 0 "remove (worktree with links)"
  [ ! -e "$w" ] || case_fail "remove (worktree with links): the folder is still there"
  # A tracked symlink is git's to delete: unlinking it would make the tree dirty.
  t="$(printf 'docs' | git -C "$d" hash-object -w --stdin)"
  git -C "$d" update-index --add --cacheinfo "120000,$t,tracked-link"
  gcommit "$d" "tracked symlink"
  git -C "$d" push -q origin HEAD:main
  wt "$d" start US-102
  expect_rc 0 "start US-102"
  w="$d.wt/US-102-beta"
  mk_link "$w/node_modules" "$d/node_modules"
  wt "$d" remove US-102
  expect_file "$d/node_modules/keep.txt" "remove (tracked symlink and a link)"
  expect_rc 0 "remove (tracked symlink and a link)"
  # A junction in place of a tracked folder with the same content is clean to
  # git, in any letter case (on Linux the other name is untracked: refused too).
  wt "$d" start US-101
  expect_rc 0 "start US-101 again"
  w="$d.wt/US-101-alpha"
  cp -R "$w/docs/stories/US-102-beta" "$x/beta"; rm -r "$w/docs/stories/US-102-beta"
  printf 'precious\n' > "$x/beta/.env"
  mk_link "$w/docs/stories/US-102-BETA" "$x/beta"
  wt "$d" remove US-101
  expect_file "$x/beta/.env" "remove (link in place of a tracked folder)"
  expect_rc 1 "remove (link in place of a tracked folder)"
  if is_windows; then expect_out "checkout -- 'docs/stories/US-102-beta'" "remove (link in place of a tracked folder): the fix"; fi
  [ -L "$w/docs/stories/US-102-BETA" ] || case_fail "remove (refused): the link is gone"
}

# F1, second kind: Git Bash shows a junction to a volume path as a plain folder.
case_story_worktree_remove_volume_junction() {
  local d w x vol; is_windows || not_applicable "junctions exist only on Windows"
  d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"; x="$d.ext"
  mkdir -p "$x" "$w/vendor/ü b"
  printf 'precious\n' > "$x/keep.txt"
  vol="$(cygpath -w "$x")"
  vol="$(MSYS_NO_PATHCONV=1 cmd.exe /c "mountvol ${vol:0:2} /L" | tr -d '\r ')${vol:3}"
  mk_link "$w/vendor/ü b/vol" "$x" "$vol"
  expect_file "$w/vendor/ü b/vol/keep.txt" "fixture (junction to $vol)"
  wt "$d" remove US-101
  (cd "$w/vendor/ü b" && MSYS_NO_PATHCONV=1 cmd.exe /c rmdir vol) >/dev/null 2>&1 || true
  expect_file "$x/keep.txt" "remove (junction to a volume path)"
  expect_rc 1 "remove (junction to a volume path)"
  expect_out 'ü b\vol' "remove (junction to a volume path) names it"
  wt "$d" remove US-101
  expect_rc 0 "remove (junction to a volume path removed)"
}

# Windows reports no link type for a junction it may not read, nor for a folder
# link made in WSL. The walk must name it, not stop: it is unlinked like others.
case_story_worktree_remove_unreadable_junction() {
  local d w x; is_windows || not_applicable "junctions exist only on Windows"
  d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"; x="$d.ext"
  mkdir -p "$x" "$w/vendor"
  printf 'precious\n' > "$x/keep.txt"
  mk_link "$w/vendor/shut" "$x"
  (cd "$w/vendor" && MSYS_NO_PATHCONV=1 icacls.exe shut /deny '*S-1-1-0:(RD)' /L) >/dev/null \
    || case_fail "fixture: icacls failed"
  wt "$d" remove US-101
  expect_file "$x/keep.txt" "remove (a junction that cannot be read)"
  expect_rc 0 "remove (a junction that cannot be read)"
  [ ! -e "$w" ] || case_fail "remove (a junction that cannot be read): the worktree is still there"
}

# F2: a worktree in an ignored folder of the story's worktree.
case_story_worktree_remove_nested() {
  local d w n x; d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"; n="$w/.claude/worktrees/help er"
  git -C "$w" worktree add -q -b helper "$n"
  printf 'precious\n' > "$n/README.md"
  wt "$d" remove US-101
  expect_file "$n/README.md" "remove (nested worktree)"
  expect_rc 1 "remove (nested worktree)"
  expect_out ".claude/worktrees/help er" "remove (nested worktree) names it"
  git -C "$d" worktree remove --force "$n"
  # A worktree of another repository is not in this one's list.
  git -C "$d.origin" worktree add -q -b other "$n" main
  printf 'precious\n' > "$n/README.md"
  wt "$d" remove US-101
  expect_file "$n/README.md" "remove (nested worktree of another repository)"
  expect_rc 1 "remove (nested worktree of another repository)"
  # The printed command must work, although it is the other repository's.
  x="$(sed -n "s/.*move it out first: \(git .*\) <new path>$/\1/p" <<< "$OUT")"
  (cd "$d" && eval "$x '$d.out'") || case_fail "the printed command failed: $x"
  expect_file "$d.out/README.md" "the printed git worktree move"
  # A folder that only shares the name's start is not inside.
  git -C "$d" worktree add -q -b near "$w-near"
  wt "$d" remove US-101
  expect_rc 0 "remove (a sibling worktree with a longer name)"
  [ -f "$w-near/README.md" ] || case_fail "remove: the sibling worktree is gone"
}

# A repository of its own inside the worktree: git status shows neither it nor
# its commits when the files equal what the story branch tracks.
case_story_worktree_remove_nested_repo() {
  local d w n; d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"; n="$w/docs/stories/US-102-beta"
  git init -q "$n"; git -C "$n" config core.autocrlf false; git -C "$n" add -A; gcommit "$n" own
  [ -z "$(git -C "$w" status --porcelain)" ] || case_fail "fixture: the nested repository should not show"
  # Listed first, so that one answer too few cannot be taken for this one's.
  git init -q "$w/vendor/a b"; gcommit "$w/vendor/a b" own --allow-empty
  wt "$d" remove US-101
  [ "$(git -C "$n" log -1 --format=%s 2>/dev/null)" = own ] || case_fail "remove (repository in a tracked folder): its commit is gone"
  expect_rc 1 "remove (repository in a tracked folder)"
  expect_out "docs/stories/US-102-beta" "remove (repository in a tracked folder) names it"
  rm -rf "$n/.git"
  wt "$d" remove US-101
  expect_rc 0 "remove (repository in an ignored folder)"
  expect_out "ignored: vendor/a b/ (a git repository" "remove names a repository in an ignored folder"
}

# F3: the worktree is on another branch.
case_story_worktree_remove_other_branch() {
  local d w; d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"
  git -C "$d" worktree move "$w" "$d.else/US-101-alpha" 2>/dev/null \
    || { mkdir -p "$d.else"; git -C "$d" worktree move "$w" "$d.else/US-101-alpha"; }
  w="$d.else/US-101-alpha"
  git -C "$w" checkout -q -b fix
  wt "$d" remove US-101
  expect_rc 1 "remove (worktree on another branch)"
  expect_out "/US-101-alpha" "remove (worktree on another branch) names the folder"
  git -C "$d" rev-parse --verify -q story/US-101-alpha >/dev/null || case_fail "remove (worktree on another branch): the story branch is gone"
  # The story branch renamed away: there is no story branch, but the folder is.
  git -C "$d" branch -D -q story/US-101-alpha
  wt "$d" remove US-101
  expect_rc 1 "remove (story branch gone, its worktree on another branch)"
  git -C "$w" checkout -q -b story/US-101-alpha
  # Two worktrees on the story branch: the advice must lead out of it.
  git -C "$d" worktree add -q -f "$d.a-second" story/US-101-alpha
  wt "$d" remove US-101
  expect_rc 1 "remove (two worktrees on the story branch)"
  expect_out "checkout --detach" "remove (two worktrees on the story branch)"
  (eval "$(sed -n 's/.*run: \(git .*--detach\).*/\1/p' <<< "$OUT")") || case_fail "the printed command failed: $OUT"
  wt "$d" remove US-101
  expect_rc 0 "remove (back on the story branch)"
  [ -f "$d.a-second/README.md" ] || case_fail "remove: the other worktree is gone"
}

# F4: the story branch is checked out in the main working tree.
case_story_worktree_start_main_tree() {
  local d; d="$(mk_wt_repo)"
  git -C "$d" checkout -q -b story/US-101-alpha origin/main
  wt "$d" start US-101
  expect_rc 1 "start (story branch in the main working tree)"
  expect_out "main working tree" "start (story branch in the main working tree)"
  expect_no_out "worktree: " "start (story branch in the main working tree)"
  git -C "$d" checkout -q main
  wt "$d" start US-101
  expect_rc 0 "start (main working tree switched away)"
}

# F5: a delete that fails halfway. The held file is open without delete sharing
# on Windows and in a read-only folder elsewhere. The worktree was moved, so its
# folder is not where `start` would put it.
case_story_worktree_remove_leftover() {
  local d w h i
  is_windows || [ "$(id -u)" -ne 0 ] || not_applicable "root can delete from a read-only folder"
  d="$(mk_started_repo)"; w="$d.moved"; h="$w/vendor/held"
  git -C "$d" worktree move "$d.wt/US-101-alpha" "$w"
  mkdir -p "$h"; printf 'x\n' > "$h/f.txt"
  if is_windows; then
    trap 'touch "$WT_RELEASE"; wait' EXIT
    WT_RELEASE="$d.release"
    powershell.exe -NoProfile -NonInteractive -Command "\$f=[IO.File]::Open('$(cygpath -w "$h/f.txt")','Open','Read','Read'); [IO.File]::WriteAllText('$(cygpath -w "$d.ready")','x'); for(\$i=0; \$i -lt 1200 -and -not (Test-Path '$(cygpath -w "$d.release")'); \$i++){Start-Sleep -Milliseconds 100}" &
    for ((i = 0; i < 600; i++)); do [ ! -e "$d.ready" ] || break; sleep 0.1; done
    [ -e "$d.ready" ] || case_fail "fixture: the file holder did not start"
  else
    chmod 555 "$h"
  fi
  wt "$d" remove US-101
  expect_rc 1 "remove (a file cannot be deleted)"
  expect_out ".moved" "remove (a file cannot be deleted) names the folder"
  [ -e "$h/f.txt" ] || case_fail "fixture: the held file was deleted"
  wt "$d" remove US-101
  expect_rc 1 "second remove (the folder is still there)"
  expect_out ".moved" "second remove names the folder"
  git -C "$d" rev-parse --verify -q story/US-101-alpha >/dev/null || case_fail "second remove: the story branch is gone"
  if is_windows; then touch "$d.release"; wait; else chmod 755 "$h"; fi
  rm -rf "$w"
  wt "$d" remove US-101
  expect_rc 0 "remove (leftover folder deleted)"
  if git -C "$d" rev-parse --verify -q story/US-101-alpha >/dev/null; then case_fail "remove (leftover deleted): the branch is still there"; fi
  # Left by an older version of the script: in the usual place, not recorded.
  mkdir -p "$d.wt/US-102-beta"
  wt "$d" remove US-102
  expect_rc 1 "remove (folder left, no branch)"
  git -C "$d" branch story/US-102-beta origin/main
  wt "$d" remove US-102
  expect_rc 1 "remove (folder left, branch there)"
  # The same name in a shared STORY_WORKTREE_DIR, but another repository's.
  git -C "$d" branch -q -D story/US-102-beta
  rmdir "$d.wt/US-102-beta"
  git -C "$d.origin" worktree add -q -b other "$d.wt/US-102-beta" main
  wt "$d" remove US-102
  expect_rc 0 "remove (the folder is another repository's worktree)"
}

case_story_worktree_remove_lists_ignored() {
  local d w; d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"
  git -C "$d" config status.showUntrackedFiles no
  mkdir -p "$w/vendor/ü"; printf 'x\n' | tee "$w/.env" "$w/vendor/ü/a.txt" "$w/vendor/b.txt" >/dev/null
  wt "$d" remove US-101
  expect_rc 0 "remove (ignored files)"
  expect_out "ignored: .env" "remove names an ignored file"
  expect_out "ignored: vendor/" "remove names an ignored folder"
  expect_no_out "a.txt" "remove collapses an ignored folder"
  [ "$(tail -n 1 <<< "$OUT" | cut -d' ' -f1)" = removed: ] || case_fail "remove: the last line is not 'removed:': $OUT"
}

# Nothing is unlinked before every check has passed, git's own checks included.
case_story_worktree_remove_checks_first() {
  local d w g stash; d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"
  WT_LINKS_IN="$d"; trap unlink_all EXIT
  mkdir -p "$d/node_modules"; printf 'precious\n' > "$d/node_modules/keep.txt"
  mk_link "$w/node_modules" "$d/node_modules"
  g="$(git -C "$w" rev-parse --absolute-git-dir)"
  refused() {  # $1 = expected output, $2 = state
    wt "$d" remove US-101
    expect_rc 1 "remove ($2)"
    expect_out "$1" "remove ($2)"
    [ -L "$w/node_modules" ] || case_fail "remove ($2): refused, but the link is gone"
    expect_file "$d/node_modules/keep.txt" "remove ($2)"
  }
  git -C "$d" worktree lock "$w"
  refused "locked" "locked worktree"
  git -C "$d" worktree unlock "$w"
  # A merge that stopped keeps the edits it stashed away outside git status.
  printf 'precious\n' > "$w/README.md"
  git -C "$d" branch side "$(git -C "$d" -c user.name=t -c user.email=t@example.invalid commit-tree -p origin/main -m side 'origin/main^{tree}')"
  git -C "$w" -c user.name=t -c user.email=t@example.invalid merge -q --autostash --no-ff --no-commit side >/dev/null 2>&1
  [ -z "$(git -C "$w" status --porcelain)" ] || case_fail "fixture: the autostash should leave a clean tree"
  refused "autostash" "edits in a merge autostash"
  git -C "$w" merge --abort
  expect_file "$w/README.md" "merge --abort"
  git -C "$w" checkout -q -- README.md
  # So do a rebase and a git am left unfinished on the way back to the branch,
  # and a notes merge keeps its conflicts in the worktree's git folder.
  git -C "$w" checkout -q -b other
  printf 'side\n' > "$w/side.txt"; git -C "$w" add side.txt; gcommit "$w" side
  git -C "$w" format-patch -q -1 --stdout > "$d.patch"
  printf 'precious\n' > "$w/README.md"
  GIT_SEQUENCE_EDITOR='sed -i.bak s/^pick/edit/' \
    git -C "$w" -c user.name=t -c user.email=t@example.invalid rebase -q -i --autostash HEAD~1 >/dev/null 2>&1
  git -C "$w" checkout -q story/US-101-alpha
  [ -z "$(git -C "$w" status --porcelain)" ] || case_fail "fixture: the stopped rebase should leave a clean tree"
  refused "git rebase --quit" "edits in a rebase autostash"
  IFS= read -r stash < "$g/rebase-merge/autostash" || true
  [ "$(git -C "$w" show "$stash:README.md")" = precious ] || case_fail "remove: the rebase autostash is gone"
  git -C "$w" rebase --quit 2>/dev/null
  [ "$(git -C "$w" show 'stash@{0}:README.md')" = precious ] || case_fail "rebase --quit, as the message says, did not keep the edits"
  printf 'mine\n' > "$w/side.txt"; git -C "$w" add side.txt; gcommit "$w" mine
  if git -C "$w" -c user.name=t -c user.email=t@example.invalid am "$d.patch" >/dev/null 2>&1; then case_fail "fixture: git am should stop"; fi
  git -C "$w" reset -q --soft HEAD~1; git -C "$w" rm -q -f side.txt
  refused "git am" "patches of a stopped git am"
  [ -f "$g/rebase-apply/0001" ] || case_fail "remove: the patch queue is gone"
  git -C "$w" am --quit
  mkdir "$g/rebase-apply"   # as git rebase --apply leaves it
  refused "git rebase --quit" "unfinished rebase --apply"
  rmdir "$g/rebase-apply"
  mkdir "$g/NOTES_MERGE_WORKTREE"; printf 'precious\n' > "$g/NOTES_MERGE_WORKTREE/note"
  refused "git notes merge" "unfinished notes merge"
  expect_file "$g/NOTES_MERGE_WORKTREE/note" "remove (unfinished notes merge)"
  rm -r "$g/NOTES_MERGE_WORKTREE"
  cp "$g/index" "$d.index"; printf 'junk\n' > "$g/index"
  refused "git status failed" "unreadable index"
  cp "$d.index" "$g/index"
  mkdir "$w/sub"
  git -C "$w" update-index --add --cacheinfo "160000,$(git -C "$d" rev-parse HEAD),sub"
  gcommit "$w" submodule
  refused "not on origin/main" "unlanded commit"
  git -C "$w" push -q origin HEAD:main
  refused "submodule" "submodule"
}

# A search for links that fails halfway must not pass for "no links".
case_story_worktree_remove_scan_fails() {
  local d w t real tools="find xargs rm" mkdirs=() shims=(); d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"
  WT_LINKS_IN="$d"; trap unlink_all EXIT
  mkdir -p "$d/node_modules"; printf 'precious\n' > "$d/node_modules/keep.txt"
  mk_link "$w/node_modules" "$d/node_modules"
  if is_windows; then tools="$tools powershell.exe"; fi
  # Every stand-in is written first, with one mkdir (the git one's folder too)
  # and one chmod (US-091); the hash table gives each real path, as command -v
  # did, with no $( ).
  for t in $tools; do mkdirs+=("$d.$t"); done
  mkdir "${mkdirs[@]}" "$d.git"
  for t in $tools; do
    hash "$t" 2>/dev/null || true; real="${BASH_CMDS[$t]:-}"
    # find stops early with its exit code as the only sign; xargs fails for
    # ls-files alone, so that the unlinking itself would still work.
    case "$t" in
      find)  printf '#!/bin/sh\n"%s" "$@"\nexit 1\n' "$real" ;;
      xargs) printf '#!/bin/sh\ncase "$*" in *ls-files*) exit 1 ;; esac\nexec "%s" "$@"\n' "$real" ;;
      *)     printf '#!/bin/sh\nexit 1\n' ;;
    esac > "$d.$t/$t"
  done
  for t in $tools; do shims+=("$d.$t/$t"); done
  chmod +x "${shims[@]}"
  for t in $tools; do
    PATH="$d.$t:$PATH" wt "$d" remove US-101
    expect_rc 1 "remove ($t fails)"
    [ -L "$w/node_modules" ] || case_fail "remove ($t fails): refused, but the link is gone"
    expect_file "$d/node_modules/keep.txt" "remove ($t fails)"
  done
  rm -f "$w/node_modules"
  mv "$w" "$d.real"
  mk_link "$w" "$d.real"
  wt "$d" remove US-101
  expect_rc 1 "remove (the worktree's folder is a link)"
  expect_out "move the worktree back" "remove (the worktree's folder is a link)"
  [ -L "$w" ] || case_fail "remove (the worktree's folder is a link): the link is gone"
  [ -f "$d.real/README.md" ] || case_fail "remove (the worktree's folder is a link): its target was emptied"
  # git drops the worktree and reports success, but the folder is still there.
  rm -f "$w"; mv "$d.real" "$w"
  hash git; real="${BASH_CMDS[git]}"
  printf '#!/bin/sh\ncase "$*" in "worktree remove"*) rm -rf "%s"; exit 0 ;; esac\nexec "%s" "$@"\n' \
    "$(git -C "$w" rev-parse --absolute-git-dir)" "$real" > "$d.git/git"
  chmod +x "$d.git/git"
  PATH="$d.git:$PATH" wt "$d" remove US-101
  expect_rc 1 "remove (git reports success, the folder is left)"
  git -C "$d" rev-parse --verify -q story/US-101-alpha >/dev/null || case_fail "remove (the folder is left): the branch is gone"
}

# --- US-053: the states US-034 left open -----------------------------------------

# A bare ID that `start` refuses must not let `remove` pick an epic story.
case_story_worktree_remove_ambiguous_id() {
  local d w; d="$(mk_wt_repo)"; w="$d.wt/E07-US-103-one"
  wt "$d" start E07-US-103
  expect_rc 0 "start E07-US-103"
  wt "$d" remove US-103
  expect_rc 1 "remove US-103 (two epic packets, one branch)"
  expect_out "several packets carry US-103 on origin/main" "remove US-103"
  expect_out "E07-US-103" "remove US-103 names the qualified ids"
  [ -f "$w/README.md" ] || case_fail "remove US-103: the epic story's worktree is gone"
  git -C "$d" rev-parse --verify -q story/E07-US-103-one >/dev/null || case_fail "remove US-103: the branch is gone"
  wt "$d" remove E07-US-103
  expect_rc 0 "remove E07-US-103"
}

# US-064: top-<ID> names the packet outside the epics when an epic packet shares
# its ID, in every command; `remove` refuses the bare ID also for a top-level
# story's branch.
case_story_worktree_top_level_shared_id() {
  local d w; d="$(mk_wt_repo)"; w="$d.wt/US-007-top"
  # US-105, used at the end, goes in the same push (US-091): no start before
  # then reads it.
  mk_scan_packet "$d/docs/stories/US-105-eta.md" todo
  printf '\n## Blocked By\n\n- top-US-007\n' >> "$d/docs/stories/US-105-eta.md"
  push_packet "$d" US-007-top.md todo
  wt "$d" start US-007
  expect_rc 1 "start US-007 (a top-level and an epic packet)"
  expect_out "name one: top-US-007, E07-US-007" "start US-007 names both qualified ids"
  wt "$d" start top-US-007
  expect_rc 0 "start top-US-007"
  expect_out "branch: story/US-007-top" "start top-US-007 (the branch has no qualifier)"
  [ -f "$w/README.md" ] || case_fail "start top-US-007: no worktree at $w"
  wt "$d" start E07-US-007
  expect_rc 0 "start E07-US-007 (beside the top-level story)"
  expect_out "branch: story/E07-US-007-big" "start E07-US-007"
  wt "$d" path top-US-007
  expect_rc 0 "path top-US-007"
  expect_out "US-007-top" "path top-US-007"
  expect_no_out "E07-US-007-big" "path top-US-007 (not the epic story's worktree)"
  wt "$d" path US-007
  expect_rc 1 "path US-007 (two branches)"
  expect_out "top-US-007" "path US-007 names top-US-007"
  wt "$d" remove E07-US-007
  expect_rc 0 "remove E07-US-007"
  wt "$d" remove US-007
  expect_rc 1 "remove US-007 (the top-level story's branch, an epic packet shares the id)"
  expect_out "several packets carry US-007 on origin/main" "remove US-007"
  [ -f "$w/README.md" ] || case_fail "remove US-007: the top-level story's worktree is gone"
  git -C "$d" rev-parse --verify -q story/US-007-top >/dev/null || case_fail "remove US-007: the branch is gone"
  wt "$d" remove top-US-007
  expect_rc 0 "remove top-US-007"
  expect_out "branch story/US-007-top" "remove top-US-007"
  # A blocker can name the top-level story the same way.
  wt "$d" start US-105
  expect_rc 1 "start US-105 (blocked by top-US-007)"
  expect_out "is blocked by top-US-007 (todo)" "start US-105 (blocked by top-US-007)"
  # Two packets outside the epics: the qualified id does not tell them apart.
  mkdir -p "$d/docs/stories/US-007-dup"
  push_packet "$d" US-007-dup/execplan.md todo
  wt "$d" start top-US-007
  expect_rc 1 "start top-US-007 (two top-level packets)"
  expect_out "several packets carry top-US-007 on origin/main" "start top-US-007 (two top-level packets)"
  expect_out "rename or delete all but one" "start top-US-007 (two top-level packets)"
}

# A fetch does not move origin/HEAD, so `start` says when it is unset or is not
# the remote's default branch.
case_story_worktree_start_origin_head() {
  local d; d="$(mk_wt_repo)"
  git -C "$d.origin" symbolic-ref HEAD refs/heads/main
  git -C "$d" config remote.origin.followRemoteHEAD never   # git 2.48+ sets it on fetch
  wt "$d" start US-101
  expect_rc 0 "start US-101 (origin/HEAD agrees)"
  expect_no_out "warn:" "start US-101 (origin/HEAD agrees)"
  git -C "$d.origin" branch trunk main
  git -C "$d.origin" symbolic-ref HEAD refs/heads/trunk
  wt "$d" start US-102
  expect_rc 0 "start US-102 (origin/HEAD is stale)"
  expect_out "warn: origin/HEAD is origin/main, but the remote's default branch is trunk" "start US-102 (stale)"
  expect_out "git remote set-head origin -a" "start US-102 (stale) names the fix"
  git -C "$d" symbolic-ref -d refs/remotes/origin/HEAD
  wt "$d" start US-007
  expect_rc 0 "start US-007 (origin/HEAD is unset)"
  expect_out "warn: origin/HEAD is not set, so origin/main is taken as the main branch" "start US-007 (unset)"
  expect_out "git remote set-head origin -a" "start US-007 (unset) names the fix"
  run env -C "$d" STORY_WORKTREE_DIR="$d.wt" DEVIATION_MAIN=origin/main bash scripts/story-worktree.sh start US-007
  expect_rc 0 "start US-007 (DEVIATION_MAIN)"
  expect_no_out "warn:" "start US-007 (DEVIATION_MAIN names the main branch)"
  git -C "$d" remote set-head origin -a >/dev/null
  wt "$d" start US-007
  expect_rc 0 "start US-007 (after set-head)"
  expect_no_out "warn:" "start US-007 (after set-head)"
  # origin's refs are read with one git call (US-091). Where that could answer
  # otherwise than git name by name, git is asked as before: origin/HEAD on an
  # annotated tag (rev-parse peels it), and a local branch origin/trunk, which
  # makes the short name of the remote one remotes/origin/trunk.
  git -C "$d" -c user.name=t -c user.email=t@example.invalid tag -a -m t t1 origin/main
  git -C "$d" update-ref refs/remotes/origin/tagged refs/tags/t1
  git -C "$d" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/tagged
  wt "$d" start US-104
  expect_rc 1 "start US-104 (origin/HEAD on an annotated tag)"
  expect_out "no packet for US-104 on origin/tagged" "start US-104 (origin/HEAD on an annotated tag)"
  git -C "$d" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/trunk
  git -C "$d" update-ref refs/heads/origin/trunk main
  wt "$d" start US-104
  expect_rc 1 "start US-104 (a local branch origin/trunk)"
  expect_out "no packet for US-104 on remotes/origin/trunk" "start US-104 (a local branch origin/trunk)"
}

# The branch is deleted only at the commit that was checked to be on main.
case_story_worktree_remove_late_commit() {
  local d w s; d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"; s="$d.late"
  # A git that commits to the story branch just before it removes the worktree.
  mkdir "$s"
  printf '#!/bin/sh\ncase "$*" in "worktree remove"*) "%s" -C "%s" commit -q --allow-empty -m late ;; esac\nexec "%s" "$@"\n' \
    "$(command -v git)" "$w" "$(command -v git)" > "$s/git"
  chmod +x "$s/git"
  PATH="$s:$PATH" wt "$d" remove US-101
  expect_rc 1 "remove (a commit made during the removal)"
  expect_out "could not delete story/US-101-alpha" "remove (a commit made during the removal)"
  [ "$(git -C "$d" log -1 --format=%s story/US-101-alpha 2>/dev/null)" = late ] \
    || case_fail "remove: the commit made during the removal lost its branch"
  wt "$d" remove US-101
  expect_rc 1 "remove (the late commit is not landed)"
  expect_out "not on origin/main" "remove (the late commit is not landed)"
  git -C "$d" push -q origin story/US-101-alpha:main
  # A bisect in another worktree still needs the branch; update-ref does not look.
  git -C "$d" worktree add -q "$d.bisect" story/US-101-alpha
  git -C "$d.bisect" bisect start HEAD HEAD~2 >/dev/null 2>&1
  [ "$(git -C "$d.bisect" rev-parse --abbrev-ref HEAD)" = HEAD ] || case_fail "fixture: the bisect should detach HEAD"
  wt "$d" remove US-101
  expect_rc 1 "remove (the story branch is being bisected)"
  expect_out "story/US-101-alpha is in use" "remove (the story branch is being bisected)"
  git -C "$d" rev-parse --verify -q story/US-101-alpha >/dev/null || case_fail "remove (bisect): the branch is gone"
  git -C "$d.bisect" bisect reset >/dev/null 2>&1
  git -C "$d.bisect" checkout -q --detach
  wt "$d" remove US-101
  expect_rc 0 "remove (the bisect is over)"
  [ -z "$(git -C "$d" config --get-regexp '^branch\.story/')" ] \
    || case_fail "remove: the deleted branch's config section is left"
}

# A folder mounted inside the worktree: the delete would empty what is mounted.
# A bind mount needs a mount namespace, so this runs where unshare can make one.
case_story_worktree_remove_mount_point() {
  local d w x; is_windows && not_applicable "Windows mount points are reparse points (remove_volume_junction)"
  unshare -Urm true 2>/dev/null || not_applicable "unshare cannot make a user mount namespace here"
  d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"; x="$d.ext"
  mkdir -p "$x" "$w/vendor/m nt"
  printf 'precious\n' > "$x/keep.txt"
  run unshare -Urm bash -c 'mount --bind "$1" "$2" && cd "$3" && STORY_WORKTREE_DIR="$3.wt" bash scripts/story-worktree.sh remove US-101' \
    _ "$x" "$w/vendor/m nt" "$d"
  expect_file "$x/keep.txt" "remove (a folder mounted inside the worktree)"
  expect_rc 1 "remove (a folder mounted inside the worktree)"
  expect_out "vendor/m nt is a mount point" "remove (a folder mounted inside the worktree) names it"
  [ -d "$w" ] || case_fail "remove (mount point): the worktree is gone"
  wt "$d" remove US-101
  expect_rc 0 "remove (nothing mounted any more)"
  expect_file "$x/keep.txt" "remove (nothing mounted any more)"
}

# Per-worktree refs live in the worktree's git folder and go with it.
case_story_worktree_remove_worktree_refs() {
  local d w held; d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"
  # A per-worktree ref at a landed commit does not hold anything.
  git -C "$w" update-ref refs/worktree/landed HEAD
  gcommit "$w" kept --allow-empty
  held="$(git -C "$w" rev-parse HEAD)"
  git -C "$w" update-ref refs/worktree/keep HEAD
  git -C "$w" reset -q --hard HEAD~1
  wt "$d" remove US-101
  expect_rc 1 "remove (a refs/worktree/ ref holds an unlanded commit)"
  expect_out "refs/worktree/keep" "remove (refs/worktree/) names the ref"
  expect_no_out "refs/worktree/landed" "remove (refs/worktree/) skips the landed ref"
  [ -d "$w" ] || case_fail "remove (refs/worktree/): the worktree is gone"
  [ "$(git -C "$w" rev-parse refs/worktree/keep)" = "$held" ] || case_fail "remove (refs/worktree/): the ref is gone"
  git -C "$w" push -q origin "$held:main"
  wt "$d" remove US-101
  expect_rc 0 "remove (the commit the ref holds is landed)"
  [ ! -e "$w" ] || case_fail "remove (refs/worktree/ landed): the worktree is still there"
}

# A worktree moved to a folder without the story's name and switched away is
# still the story's: git keeps the name of its first folder.
case_story_worktree_remove_moved_away() {
  local d w; d="$(mk_wt_repo)"; w="$d.else/plain"
  # An older folder of the same name makes git number the story's: US-101-alpha1.
  git -C "$d" worktree add -q --detach "$d.other/US-101-alpha" origin/main
  git -C "$d" worktree move "$d.other/US-101-alpha" "$d.other/old"
  wt "$d" start US-101
  expect_rc 0 "start US-101"
  git -C "$d" worktree remove "$d.other/old"
  [ -d "$d/.git/worktrees/US-101-alpha1" ] || case_fail "fixture: git should number the worktree US-101-alpha1"
  mkdir -p "$d.else"
  git -C "$d" worktree move "$d.wt/US-101-alpha" "$w"
  git -C "$w" checkout -q -b fix
  wt "$d" remove US-101
  expect_rc 1 "remove (the worktree was moved and switched)"
  expect_out ".else/plain was moved and is not on story/US-101-alpha" "remove (moved and switched) names the folder"
  git -C "$d" rev-parse --verify -q story/US-101-alpha >/dev/null || case_fail "remove (moved and switched): the branch is gone"
  mv "$w" "$d.away"
  wt "$d" remove US-101
  expect_rc 1 "remove (the moved folder is missing)"
  expect_out "git worktree repair" "remove (the moved folder is missing)"
  git -C "$d" rev-parse --verify -q story/US-101-alpha >/dev/null || case_fail "remove (missing folder): the branch is gone"
  mv "$d.away" "$w"
  # To keep that folder: give the story a worktree again, then remove that one.
  wt "$d" start US-101
  expect_rc 0 "start US-101 (a second worktree)"
  wt "$d" remove US-101
  expect_rc 0 "remove (the story has its own worktree again)"
  [ -f "$w/README.md" ] || case_fail "remove: the moved worktree is gone"
  [ "$(git -C "$w" rev-parse --abbrev-ref HEAD)" = fix ] || case_fail "remove: the moved worktree lost its branch"
}

# --- Runner --------------------------------------------------------------------------

# US-038 (ledger presented-story-evidence-goes-stale): code of a story in
# human_review changed and its workpad and matrix row stayed as they were.
# mk_evidence_repo prints a repo with US-901 presented: src/a.py is declared, and
# the code, the workpad, the row and the status are committed. A copy of its
# template when there is one (US-092): nothing in its .git names its path.
mk_evidence_repo() {
  local d
  if tpl_src evidence; then copy_template "${TPL_SRC%$'\n'}" repo; return 0; fi
  new_repo d
  mkdir -p "$d/scripts" "$d/docs/stories" "$d/src"
  cp "$BASE/scripts/harness-check.sh" "$BASE/scripts/validate.sh" "$BASE/scripts/list-packets.sh" "$d/scripts/"
  printf 'a = 1\n' > "$d/src/a.py"
  ev_packet "$d/docs/stories/US-901-demo.md" in_progress src/a.py docs/note.md
  printf 'start\n' > "$d/docs/stories/US-901-demo.workpad.md"
  printf '## Matrix\n\n| Story | Contract |\n| --- | --- |\n| US-901 (demo) | old |\n| US-9012 | other |\n' > "$d/docs/TEST_MATRIX.md"
  ev_commit "$d" work
  ev_packet "$d/docs/stories/US-901-demo.md" human_review src/a.py docs/note.md
  ev_commit "$d" present
  printf '%s\n' "$d"
}
ev_packet() { mk_scan_packet "$@"; printf '\n## Acceptance Criteria\n\n- a\n' >> "$1"; }
ev_commit() { git -C "$1" add -A; gcommit "$1" "$2"; }
EV_WARN="warn: evidence: docs/stories/US-901-demo.md"

case_evidence_stale_warns() {
  local d; d="$(mk_evidence_repo)"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (just presented)"
  expect_no_out "warn: evidence" "harness-check (just presented)"
  printf 'a = 2\n' > "$d/src/a.py"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (uncommitted change)"
  expect_out "$EV_WARN: in human_review, but src/a.py changed after its workpad and its docs/TEST_MATRIX.md row" "harness-check (uncommitted change)"
  ev_commit "$d" fix
  run bash "$d/scripts/harness-check.sh"
  expect_out "src/a.py changed after its workpad and its docs/TEST_MATRIX.md row" "harness-check (committed change)"
  # Renewed one by one; the row of US-9012 is not the row of US-901.
  printf 'again\n' >> "$d/docs/stories/US-901-demo.workpad.md"
  sed -i 's/other/changed/' "$d/docs/TEST_MATRIX.md"
  run bash "$d/scripts/harness-check.sh"
  expect_out "src/a.py changed after its docs/TEST_MATRIX.md row" "harness-check (workpad renewed, uncommitted)"
  ev_commit "$d" workpad
  run bash "$d/scripts/harness-check.sh"
  expect_out "src/a.py changed after its docs/TEST_MATRIX.md row" "harness-check (workpad renewed)"
  sed -i 's/old/new/' "$d/docs/TEST_MATRIX.md"
  run bash "$d/scripts/harness-check.sh"
  expect_no_out "warn: evidence" "harness-check (row renewed, uncommitted)"
  ev_commit "$d" row
  run bash "$d/scripts/harness-check.sh"
  expect_no_out "warn: evidence" "harness-check (all renewed)"
  # Renewed once does not cover the next change.
  printf 'a = 3\n' > "$d/src/a.py"
  ev_commit "$d" fix2
  run bash "$d/scripts/harness-check.sh"
  expect_out "src/a.py changed after its workpad and its docs/TEST_MATRIX.md row" "harness-check (changed again)"
}

# A packet named with another ID prefix (BUG-901) is a normal-lane packet too:
# its Declared Files are its own, and its matrix row is found by its ID.
case_evidence_stale_any_id_shape() {
  local d; new_repo d
  mkdir -p "$d/scripts" "$d/docs/stories" "$d/src"
  cp "$BASE/scripts/harness-check.sh" "$BASE/scripts/validate.sh" "$BASE/scripts/list-packets.sh" "$d/scripts/"
  printf 'a = 1\n' > "$d/src/a.py"
  ev_packet "$d/docs/stories/BUG-901-crash.md" in_progress src/a.py
  printf 'start\n' > "$d/docs/stories/BUG-901-crash.workpad.md"
  printf '## Matrix\n\n| Story | Contract |\n| --- | --- |\n| BUG-901 (crash) | old |\n' > "$d/docs/TEST_MATRIX.md"
  ev_commit "$d" work
  ev_packet "$d/docs/stories/BUG-901-crash.md" human_review src/a.py
  ev_commit "$d" present
  run bash "$d/scripts/harness-check.sh"
  expect_no_out "warn: evidence" "harness-check (BUG-901 just presented)"
  printf 'a = 2\n' > "$d/src/a.py"
  run bash "$d/scripts/harness-check.sh"
  expect_out "warn: evidence: docs/stories/BUG-901-crash.md: in human_review, but src/a.py changed after its workpad and its docs/TEST_MATRIX.md row" "harness-check (BUG-901, code changed)"
  sed -i 's/old/new/' "$d/docs/TEST_MATRIX.md"
  printf 'again\n' >> "$d/docs/stories/BUG-901-crash.workpad.md"
  run bash "$d/scripts/harness-check.sh"
  expect_no_out "warn: evidence" "harness-check (BUG-901, workpad and row renewed)"
}

# US-095: ev_declared took any file whose name starts <letters>-<digits> for a
# normal packet, so a bundle document named phase-2.md that declares a file was
# attributed to itself, and the bundle story's evidence warning missed the file.
# harness-check now tells the awk which files are normal packets.
case_evidence_stale_bundle_document_id_name() {
  local d b t; d="$(mk_evidence_repo)"; b="$d/docs/stories/US-902-big"
  rm "$d"/docs/stories/US-901-demo*; mkdir -p "$b"
  printf 'w\n' > "$b/workpad.md"
  mk_scan_packet "$b/phase-2.md" - src/a.py
  printf '# x\n\n## Status\n\nhuman_review\n' > "$b/execplan.md"
  printf '| US-902 (big) | old |\n' >> "$d/docs/TEST_MATRIX.md"
  ev_commit "$d" present
  printf 'x = 9\n' > "$d/src/a.py"
  t="harness-check (bundle document phase-2.md declares src/a.py)"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "$t"
  expect_out "warn: evidence: docs/stories/US-902-big/execplan.md: in human_review, but src/a.py changed after its workpad and its docs/TEST_MATRIX.md row" "$t"
  expect_no_out "phase-2.md:" "$t"
}

# US-095: list-packets.sh --ids prints each packet's (and workpad's) story ID
# and epic, "-" for none, so callers stop parsing names; deviations.sh reads the
# workpads' IDs from it, and a bundle folder without an ID still names its
# entries by the folder.
case_packet_lister_ids() {
  local d s want wpads t; new_repo d; s="$d/docs/stories"
  mkdir -p "$d/scripts" "$s/US-003-b" "$s/plan-v2" "$s/epics/E07-x" "$s/epics/E100-big/US-005"
  cp "$BASE/scripts/list-packets.sh" "$BASE/scripts/deviations.sh" "$d/scripts/"
  for t in BUG-002-k.md US-001-a.md US-003-b/execplan.md plan-v2/execplan.md \
           epics/E07-x/US-004-c.md epics/E100-big/US-005/execplan.md; do
    printf '# x\n\n## Status\n\ntodo\n' > "$s/$t"
  done
  for t in US-001-a.workpad.md plan-v2/workpad.md epics/E07-x/US-004-c.workpad.md; do
    printf '# W\n\n## Deviations\n\n### D1 — x  (status: open)\n' > "$s/$t"
  done
  want="$(LC_ALL=C sort <<< "docs/stories/BUG-002-k.md	BUG-002	-
docs/stories/US-001-a.md	US-001	-
docs/stories/US-003-b/execplan.md	US-003	-
docs/stories/plan-v2/execplan.md	-	-
docs/stories/epics/E07-x/US-004-c.md	US-004	E07
docs/stories/epics/E100-big/US-005/execplan.md	US-005	E100")"
  wpads="$(LC_ALL=C sort <<< "docs/stories/US-001-a.workpad.md	US-001	-
docs/stories/plan-v2/workpad.md	-	-
docs/stories/epics/E07-x/US-004-c.workpad.md	US-004	E07")"
  ev_commit "$d" packets
  run bash "$d/scripts/list-packets.sh" --ids
  expect_rc 0 "list-packets.sh --ids"
  [ "$OUT" = "$want" ] || case_fail "list-packets.sh --ids: expected $(tr '\n\t' '~ ' <<< "$want"), got: $(tr '\n\t' '~ ' <<< "$OUT")"
  run bash "$d/scripts/list-packets.sh" --ref HEAD --ids
  [ "$OUT" = "$want" ] || case_fail "list-packets.sh --ref HEAD --ids: expected $(tr '\n\t' '~ ' <<< "$want"), got: $(tr '\n\t' '~ ' <<< "$OUT")"
  run bash "$d/scripts/list-packets.sh" --workpads --ids
  [ "$OUT" = "$wpads" ] || case_fail "list-packets.sh --workpads --ids: expected $(tr '\n\t' '~ ' <<< "$wpads"), got: $(tr '\n\t' '~ ' <<< "$OUT")"
  run bash "$d/scripts/list-packets.sh"
  [ "$OUT" = "$(cut -f1 <<< "$want")" ] || case_fail "list-packets.sh without --ids: expected paths only, got: $(tr '\n' ' ' <<< "$OUT")"
  run bash "$d/scripts/deviations.sh"
  expect_rc 0 "deviations.sh (IDs from list-packets.sh --ids)"
  expect_out "US-001 D1 open | x | invariant: (missing) | docs/stories/US-001-a.workpad.md" "deviations.sh (root workpad)"
  expect_out "plan-v2 D1 open | x | invariant: (missing) | docs/stories/plan-v2/workpad.md" "deviations.sh (bundle folder without an ID)"
  expect_out "E07-US-004 D1 open | x | invariant: (missing) | docs/stories/epics/E07-x/US-004-c.workpad.md" "deviations.sh (epic workpad)"
  run bash "$d/scripts/deviations.sh" --story E07-US-004
  expect_out "entries: 1, open: 1" "deviations.sh --story E07-US-004"
}

# US-095: the story-ID and epic shapes are written out where a script reads an
# ID that is not a listed path (a command argument, a branch name, a "Blocked
# By" line, a closure claim), so list-packets.sh --ids cannot serve them. Every
# such literal in scripts/*.sh and .harness/*.example must be lp_id_shape or
# lp_epic_shape of scripts/list-packets.sh, letter for letter, so the copies
# cannot drift apart again (deviations.sh took [Ee] where the rest took E).
case_story_id_shape_one() {
  local lp="$BASE/scripts/list-packets.sh" id ep hits line m bad=""
  id="$(sed -n "s/^lp_id_shape='\(.*\)'\$/\1/p" "$lp")"
  ep="$(sed -n "s/^lp_epic_shape='\(.*\)'\$/\1/p" "$lp")"
  [ -n "$id" ] && [ -n "$ep" ] \
    || case_fail "scripts/list-packets.sh: no lp_id_shape='...' or lp_epic_shape='...' line, the one definition the copies are checked against"
  # Anything shaped like a story ID (one or more bracket classes, a dash, [0-9])
  # or an epic ([Ee] or E, then [0-9]). list-packets.sh, which holds the
  # definition (and coarse globs before it), is not scanned.
  hits="$(cd "$BASE" && grep -noE '(\[[^]]*\][+*]?)+-\[0-9\][+*]?|(\[[Ee]+\]|[Ee])\[0-9\][+*]?' scripts/*.sh .harness/*.example \
    | grep -v '^scripts/list-packets\.sh:')" || true
  [ -n "$hits" ] || case_fail "no story-ID shape found in scripts/*.sh or .harness/*.example; this case's pattern no longer matches how the scripts write it"
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    m="${line#*:*:}"
    [ "$m" = "$id" ] || [ "$m" = "$ep" ] || bad="${bad:+$bad, }$line"
  done <<< "$hits"
  [ -z "$bad" ] || case_fail "story-ID or epic shape other than '$id' / '$ep' (lp_id_shape / lp_epic_shape of scripts/list-packets.sh): $bad — write it as list-packets.sh does, or read the ID from list-packets.sh --ids"
}

case_evidence_stale_silent() {
  local d; d="$(mk_evidence_repo)"
  # A docs/ file, an undeclared file, and a commit that presents with code.
  printf 'n\n' > "$d/docs/note.md"; printf 'b = 1\n' > "$d/src/b.py"
  ev_commit "$d" other
  run bash "$d/scripts/harness-check.sh"
  expect_no_out "warn: evidence" "harness-check (docs/ and undeclared files)"
  ev_packet "$d/docs/stories/US-901-demo.md" rework src/a.py
  printf 'a = 2\n' > "$d/src/a.py"
  ev_commit "$d" rework
  run bash "$d/scripts/harness-check.sh"
  expect_no_out "warn: evidence" "harness-check (rework)"
  printf 'a = 22\n' > "$d/src/a.py"
  ev_commit "$d" rework2
  ev_packet "$d/docs/stories/US-901-demo.md" human_review src/a.py
  run bash "$d/scripts/harness-check.sh"
  expect_no_out "warn: evidence" "harness-check (being presented, uncommitted)"
  ev_commit "$d" present2
  run bash "$d/scripts/harness-check.sh"
  expect_no_out "warn: evidence" "harness-check (presented again)"
  ev_packet "$d/docs/stories/US-901-demo.md" "done" src/a.py
  ev_commit "$d" close
  printf 'a = 3\n' > "$d/src/a.py"
  run bash "$d/scripts/harness-check.sh"
  expect_no_out "warn: evidence" "harness-check (done)"
  rm -rf "$d/.git"
  ev_packet "$d/docs/stories/US-901-demo.md" human_review src/a.py
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (no git repository)"
  expect_no_out "warn: evidence" "harness-check (no git repository)"
}

# Another story that declares the file answers for the change.
case_evidence_stale_other_story() {
  local d; d="$(mk_evidence_repo)"
  ev_packet "$d/docs/stories/US-902-next.md" in_progress src/a.py
  printf 'w\n' > "$d/docs/stories/US-902-next.workpad.md"
  ev_commit "$d" next
  printf 'a = 2\n' > "$d/src/a.py"
  run bash "$d/scripts/harness-check.sh"
  expect_no_out "warn: evidence" "harness-check (another story in progress)"
  ev_packet "$d/docs/stories/US-902-next.md" "done" src/a.py
  printf 'result\n' >> "$d/docs/stories/US-902-next.workpad.md"
  ev_commit "$d" next-done
  run bash "$d/scripts/harness-check.sh"
  expect_no_out "warn: evidence" "harness-check (recorded by the other story)"
  printf 'a = 3\n' > "$d/src/a.py"
  ev_commit "$d" later
  run bash "$d/scripts/harness-check.sh"
  expect_out "$EV_WARN: in human_review, but src/a.py changed" "harness-check (changed after the other story closed)"
}

# A high-risk bundle in an epic, declared files in a sibling document, CRLF, and
# a matrix row of the same ID in another epic. Then the end of validate.sh quick.
case_evidence_stale_bundle_and_quick() {
  local d b i; d="$(mk_evidence_repo)"; b="$d/docs/stories/epics/E07-x/US-901-big"
  rm "$d"/docs/stories/US-901-demo*; mkdir -p "$b"
  printf 'w\n' > "$b/workpad.md"
  mk_scan_packet "$b/design.md" - src/a.py "src/b.py  " src/c.py src/d.py src/e.py
  printf '# x\n\n## Status\n\nhuman_review\n' > "$b/execplan.md"
  to_crlf "$b/execplan.md"; to_crlf "$b/design.md"
  printf '| E07 US-901 | mine |\n| E08 US-901 | theirs |\n' >> "$d/docs/TEST_MATRIX.md"
  ev_commit "$d" present
  for i in a b c d e; do printf 'x = 9\n' > "$d/src/$i.py"; done
  printf 'again\n' >> "$b/workpad.md"
  sed -i 's/theirs/changed/' "$d/docs/TEST_MATRIX.md"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 0 "validate.sh quick (stale evidence)"
  expect_out "US-901-big/execplan.md: in human_review, but src/a.py, src/b.py, src/c.py and 2 more changed after its docs/TEST_MATRIX.md row" "validate.sh quick (bundle)"
  grep -q '^warn: evidence: ' <<< "$(tail -n 1 <<< "$OUT")" || case_fail "validate.sh quick: the last line should repeat the warning, got: $(tail -n 1 <<< "$OUT")"
  sed -i 's/mine/renewed/' "$d/docs/TEST_MATRIX.md"
  run bash "$d/scripts/validate.sh" quick
  expect_no_out "warn: evidence" "validate.sh quick (row of the epic renewed)"
  [ "$(tail -n 1 <<< "$OUT")" = "=== validate:quick passed ===" ] || case_fail "validate.sh quick: last line changed without a warning"
  printf '# x\n' > "$d/docs/stories/US-903-bad.md"
  run bash "$d/scripts/validate.sh" quick
  expect_rc 1 "validate.sh quick (harness-check fails)"
  expect_out "US-903-bad.md: missing '## Status'" "validate.sh quick (harness-check fails)"
  expect_out "Error: harness-check failed" "validate.sh quick (harness-check fails)"
}

# US-061: with the harness in a subfolder, git printed the changed files from
# the top of the repository, so none matched a declared file; and a pre-commit
# hook of a linked worktree exports GIT_DIR, so git also took the subfolder for
# the top of the worktree. Either way the stale evidence was not reported.
case_evidence_stale_hook_subfolder() {
  local r w a t; new_repo r; w="$r-wt"; a="$r/app"
  mkdir -p "$a/scripts" "$a/docs/stories" "$a/src"
  cp "$BASE/scripts/harness-check.sh" "$BASE/scripts/list-packets.sh" "$a/scripts/"
  printf 'a = 1\n' > "$a/src/a.py"
  ev_packet "$a/docs/stories/US-901-demo.md" in_progress src/a.py
  printf 'start\n' > "$a/docs/stories/US-901-demo.workpad.md"
  printf '## Matrix\n\n| Story | Contract |\n| --- | --- |\n| US-901 (demo) | old |\n' > "$a/docs/TEST_MATRIX.md"
  ev_commit "$r" work
  ev_packet "$a/docs/stories/US-901-demo.md" human_review src/a.py
  ev_commit "$r" present
  git -C "$r" worktree add -q "$w" -b wt
  printf 'a = 2\n' > "$w/app/src/a.py"
  t="harness-check (subfolder of a linked worktree)"
  run bash "$w/app/scripts/harness-check.sh"
  expect_rc 0 "$t"
  expect_out "$EV_WARN: in human_review, but src/a.py changed after its workpad and its docs/TEST_MATRIX.md row" "$t"
  printf '#!/bin/sh\nexec bash app/scripts/harness-check.sh\n' > "$r/.git/hooks/pre-commit"
  chmod +x "$r/.git/hooks/pre-commit"
  git -C "$w" add app/src/a.py
  t="git commit (pre-commit hook of a linked worktree)"
  run gcommit "$w" fix
  expect_rc 0 "$t"
  expect_out "$EV_WARN: in human_review, but src/a.py changed after its workpad and its docs/TEST_MATRIX.md row" "$t"
}


# --- US-043: every message a gate prints has a case -----------------------------
# A trace of the suite (TESTS_TRACE=1) found these messages never printed.

case_harness_check_rare_messages() {
  local d; new_fixture d
  cp "$d/docs/HARNESS.md" "$d/harness.orig"
  printf '\nSee docs/decisions/0099-gone.md.\n' >> "$d/docs/HARNESS.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (HARNESS.md names a missing decision record)"
  expect_out "docs/HARNESS.md references missing decision record 'docs/decisions/0099-gone.md'" "harness-check (missing decision record)"
  cp "$d/harness.orig" "$d/docs/HARNESS.md"
  cp "$d/scripts/install-harness.sh" "$d/install.orig"
  awk '{print} /^done <<.EOF.$/ {print ".claude/skills/harness-gone/SKILL.md"}' "$d/install.orig" > "$d/scripts/install-harness.sh"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (manifest entry without a file)"
  expect_out "manifest entry '.claude/skills/harness-gone/SKILL.md' does not exist in this repo" "harness-check (manifest entry without a file)"
  cp "$d/install.orig" "$d/scripts/install-harness.sh"
  cp "$d/docs/TEST_MATRIX.md" "$d/matrix.orig"
  sed -e 's/^## Matrix/## Table/' "$d/matrix.orig" > "$d/docs/TEST_MATRIX.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (TEST_MATRIX.md without ## Matrix)"
  expect_out "docs/TEST_MATRIX.md: missing '## Matrix' section" "harness-check (TEST_MATRIX.md without ## Matrix)"
  expect_no_out "matrix header row not found" "harness-check (TEST_MATRIX.md without ## Matrix)"
  sed -e 's/^| Story | Contract |/| Item | Contract |/' "$d/matrix.orig" > "$d/docs/TEST_MATRIX.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (TEST_MATRIX.md without its header row)"
  expect_out "docs/TEST_MATRIX.md: matrix header row not found" "harness-check (TEST_MATRIX.md without its header row)"
  expect_no_out "missing '## Matrix' section" "harness-check (TEST_MATRIX.md without its header row)"
  cp "$d/matrix.orig" "$d/docs/TEST_MATRIX.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (restored fixture)"
  expect_no_out "warn: CLAUDE.md managed block" "harness-check (default CLAUDE.md budget)"
  run env HARNESS_BUDGET_CLAUDE_MD=5 bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (HARNESS_BUDGET_CLAUDE_MD=5)"
  expect_out "warn: CLAUDE.md managed block:" "harness-check (HARNESS_BUDGET_CLAUDE_MD=5)"
  expect_out "over budget (5)" "harness-check (HARNESS_BUDGET_CLAUDE_MD=5)"
}

case_deviation_scan_rare_messages() {
  local d; d="$(mk_scan_repo)"
  run env -C "$d" STORY_DIR=nope bash .harness/deviation-scan
  expect_rc 2 "deviation-scan (STORY_DIR=nope)"
  expect_out "deviation-scan: STORY_DIR 'nope' is not a directory." "deviation-scan (STORY_DIR=nope)"
  run env -C "$d" bash .harness/deviation-scan
  expect_rc 0 "deviation-scan (main, no story in progress)"
  expect_out "deviation-scan: no in_progress story — skip." "deviation-scan (main, no story in progress)"
  git -C "$d" checkout -q -b story/no-id
  run env -C "$d" bash .harness/deviation-scan
  expect_rc 0 "deviation-scan (branch story/no-id)"
  expect_out "deviation-scan: branch 'story/no-id' has no story id — skip." "deviation-scan (branch story/no-id)"
  git -C "$d" checkout -q -b story/US-950-ghost
  run env -C "$d" bash .harness/deviation-scan
  expect_rc 2 "deviation-scan (branch without a packet)"
  expect_out "deviation-scan: no packet for US-950 (branch story/US-950-ghost)" "deviation-scan (branch without a packet)"
  # Neither a story branch nor a main branch, and no workpad SHA: no base.
  git -C "$d" checkout -q -b trunk
  git -C "$d" branch -q -D main story/no-id story/US-950-ghost
  mk_scan_packet "$d/docs/stories/US-951-demo.md" in_progress src/a.js
  run env -C "$d" bash .harness/deviation-scan
  expect_rc 2 "deviation-scan (no main branch, no workpad SHA)"
  expect_out "deviation-scan: no diff base" "deviation-scan (no main branch, no workpad SHA)"
  rm -rf "$d/docs/stories"
  run env -C "$d" bash .harness/deviation-scan
  expect_rc 0 "deviation-scan (no docs/stories)"
  expect_out "deviation-scan: no docs/stories directory — skip." "deviation-scan (no docs/stories)"
}

# US-074: a missing tool is a skip, not a failure. With no git on PATH the scan
# prints one skip: line and exits 0. The scan runs no external command before
# that check (it finds the root with ${0%/*}), so PATH is an empty folder.
case_deviation_scan_without_git() {
  local d nobin w="deviation-scan (no git on PATH)"; d="$(mk_scan_repo)"
  nobin="$d/nobin"; mkdir -p "$nobin"
  run env PATH="$nobin" "$BASH" "$d/.harness/deviation-scan"
  expect_rc 0 "$w"
  expect_out "skip: deviation-scan: git is not installed" "$w"
}

case_new_story_refusals() {
  local d; new_fixture d
  run bash "$d/scripts/new-story.sh" US-960 demo --fast
  expect_rc 1 "new-story.sh --fast"
  expect_out "Error: unknown option '--fast'" "new-story.sh --fast"
  run bash "$d/scripts/new-story.sh" US-960 demo extra
  expect_rc 1 "new-story.sh with a third argument"
  expect_out "Error: unexpected argument 'extra'" "new-story.sh with a third argument"
  run bash "$d/scripts/new-story.sh" US-960
  expect_rc 1 "new-story.sh without a slug"
  expect_out "Error: usage: new-story.sh <US-ID> <slug>" "new-story.sh without a slug"
  run bash "$d/scripts/new-story.sh" US960 demo
  expect_rc 1 "new-story.sh US960"
  expect_out "Error: ID 'US960' should look like US-001" "new-story.sh US960"
  run bash "$d/scripts/new-story.sh" US-960 Demo_Slug
  expect_rc 1 "new-story.sh with slug Demo_Slug"
  expect_out "Error: slug 'Demo_Slug' should be kebab-case" "new-story.sh with slug Demo_Slug"
  run bash "$d/scripts/new-story.sh" US-960 demo
  expect_rc 0 "new-story.sh US-960 demo"
  run bash "$d/scripts/new-story.sh" US-960 demo
  expect_rc 1 "new-story.sh US-960 demo, again"
  expect_out "Error: refusing to overwrite existing 'docs/stories/US-960-demo.md'" "new-story.sh US-960 demo, again"
  run bash "$d/scripts/new-story.sh" US-961 demo --high-risk
  expect_rc 0 "new-story.sh US-961 demo --high-risk"
  run bash "$d/scripts/new-story.sh" US-961 demo --high-risk
  expect_rc 1 "new-story.sh US-961 demo --high-risk, again"
  expect_out "Error: refusing to overwrite existing 'docs/stories/US-961-demo'" "new-story.sh US-961 demo --high-risk, again"
  rm "$d/docs/templates/story.md"
  run bash "$d/scripts/new-story.sh" US-962 demo
  expect_rc 1 "new-story.sh without docs/templates/story.md"
  expect_out "Error: template 'docs/templates/story.md' not found" "new-story.sh without docs/templates/story.md"
}

# A git on PATH that fails when its arguments match the glob in GIT_FAIL_ON.
mk_git_shim() {  # $1 = folder to create
  mkdir -p "$1"
  {
    printf "#!/bin/sh\nreal='%s'\n" "$(command -v git)"
    cat <<'EOF'
case " $* " in $GIT_FAIL_ON) echo "shim: git $*: failed" >&2; exit 1 ;; esac
exec "$real" "$@"
EOF
  } > "$1/git"
  chmod +x "$1/git"
}

case_story_worktree_rare_messages() {
  local d w s; d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"; s="$d.shim"
  mk_git_shim "$s"
  wt "$d" begin US-101
  expect_rc 2 "story-worktree.sh begin"
  expect_out "usage: story-worktree.sh start|path|remove <ID>" "story-worktree.sh begin"
  wt "$d" start US101
  expect_rc 1 "start US101"
  expect_out "Error: ID 'US101' should look like US-007, E07-US-007 or top-US-007" "start US101"
  run env -C "$d" STORY_WORKTREE_DIR="$d.wt" DEVIATION_MAIN=nope bash scripts/story-worktree.sh start US-102
  expect_rc 1 "start US-102 with DEVIATION_MAIN=nope"
  expect_out "Error: DEVIATION_MAIN 'nope' is not a commit" "start US-102 with DEVIATION_MAIN=nope"
  run env -C "$d" STORY_WORKTREE_DIR="$d.wt" PATH="$s:$PATH" GIT_FAIL_ON='* worktree add *' bash scripts/story-worktree.sh start US-102
  expect_rc 1 "start US-102 (git worktree add fails, new branch)"
  expect_out "Error: git worktree add failed for story/US-102-beta" "start US-102 (new branch)"
  git -C "$d" branch -q story/US-102-beta origin/main
  run env -C "$d" STORY_WORKTREE_DIR="$d.wt" PATH="$s:$PATH" GIT_FAIL_ON='* worktree add *' bash scripts/story-worktree.sh start US-102
  expect_rc 1 "start US-102 (git worktree add fails, branch exists)"
  expect_out "Error: git worktree add failed for story/US-102-beta" "start US-102 (branch exists)"
  # A .git file under an ignored folder that names a git folder that is gone.
  mkdir -p "$w/node_modules/dep"
  printf 'gitdir: %s/gone/worktrees/dep\n' "$d" > "$w/node_modules/dep/.git"
  wt "$d" remove US-101
  expect_rc 1 "remove US-101 (a worktree of a lost repository inside)"
  expect_out "/node_modules/dep — move it out first, with the git that made it." "remove US-101 (lost repository)"
  rm -rf "$w/node_modules"
  run env -C "$d" STORY_WORKTREE_DIR="$d.wt" PATH="$s:$PATH" GIT_FAIL_ON='* --ignored *' bash scripts/story-worktree.sh remove US-101
  expect_rc 1 "remove US-101 (git status fails)"
  expect_out "Error: git status failed in " "remove US-101 (git status fails)"
  run env -C "$d" STORY_WORKTREE_DIR="$d.wt" PATH="$s:$PATH" GIT_FAIL_ON='* config branch.*.storyWorktreeLeft *' bash scripts/story-worktree.sh remove US-101
  expect_rc 1 "remove US-101 (git config cannot be written)"
  expect_out "Error: could not write to the git config" "remove US-101 (git config cannot be written)"
  [ -d "$w" ] || case_fail "remove US-101 (git config cannot be written): the worktree is gone"
  run env -C "$d" STORY_WORKTREE_DIR="$d.wt" PATH="$s:$PATH" GIT_FAIL_ON='* update-ref -d *' bash scripts/story-worktree.sh remove US-101
  expect_rc 1 "remove US-101 (the branch cannot be deleted)"
  expect_out "Error: could not delete story/US-101-alpha." "remove US-101 (the branch cannot be deleted)"
  wt "$d" remove US-101
  expect_rc 0 "remove US-101 after the failed branch delete"
  expect_out "removed:" "remove US-101 after the failed branch delete"
}

# A file:// URL for folder $1, the form curl takes on Git Bash and on Linux.
file_url() {
  if (cd "$1" && pwd -W) >/dev/null 2>&1; then printf 'file:///%s\n' "$(cd "$1" && pwd -W)"
  else printf 'file://%s\n' "$1"; fi
}

case_install_arguments() {
  local d i t; new_fixture d; i="$d/scripts/install-harness.sh"; t="$WORK/arg-target"
  run bash "$i" -y -d
  expect_rc 1 "install -d without a path"
  expect_out "Error: -d requires a path" "install -d without a path"
  run bash "$i" -y --quiet "$t"
  expect_rc 1 "install --quiet"
  expect_out "Error: Unknown option: --quiet" "install --quiet"
  run bash "$i" -y "$t" "$t.2"
  expect_rc 1 "install with two targets"
  expect_out "Error: Only one target path is supported" "install with two targets"
  run bash "$i" -y "$t" -- "$t.2"
  expect_rc 1 "install with a target before and after --"
  expect_out "Error: Only one target path is supported" "install with a target before and after --"
  run bash "$i" -y -- "$t" "$t.2"
  expect_rc 1 "install with two targets after --"
  expect_out "Error: Unexpected extra arguments" "install with two targets after --"
  run bash "$i" -y "$WORK/no/such/target"
  expect_rc 1 "install into a folder whose parent does not exist"
  expect_out "Error: Parent directory does not exist: $WORK/no/such" "install, missing parent"
  printf 'x\n' > "$t.file"
  run bash "$i" -y "$t.file"
  expect_rc 1 "install into a path that is a file"
  expect_out "Error: Target directory could not be created: " "install into a path that is a file"
  [ ! -e "$t" ] && [ ! -e "$t.2" ] || case_fail "install: a refused run created a target"
  mkdir -p "$t/docs"
  run bash "$i" -y "$t"
  expect_rc 1 "install -y into a target with docs/"
  expect_out "Warning: target already contains protected Harness paths: docs/" "install -y into a target with docs/"
  expect_out "Use an empty target directory" "install -y into a target with docs/"
  run bash "$i" -y --stop "$t"
  expect_rc 1 "install --stop into a target with docs/"
  expect_out "Warning: target already contains protected Harness paths: docs/" "install --stop into a target with docs/"
  expect_no_out "Use an empty target directory" "install --stop into a target with docs/"
  [ -z "$(ls -A "$t/docs")" ] || case_fail "install: a refused run wrote into docs/"
}

case_install_source_problems() {
  local d i t; new_fixture d; i="$d/scripts/install-harness.sh"; t="$WORK/src-target"
  cp "$d/CLAUDE.md" "$d/claude.orig"
  grep -v 'HARNESS:' "$d/claude.orig" > "$d/CLAUDE.md"
  run bash "$i" -y "$t"
  expect_rc 1 "install from a CLAUDE.md without the managed block"
  expect_out "Error: Source CLAUDE.md has no HARNESS:BEGIN/END block" "install, CLAUDE.md without block"
  cp "$d/claude.orig" "$d/CLAUDE.md"
  rm -rf "$t"
  run bash "$i" -y "$t"
  expect_rc 0 "install (full source)"
  mv "$d/docs/GLOSSARY.md" "$d/glossary.orig"
  run bash "$i" -y --update "$t"
  expect_rc 1 "install --update, a managed file missing from the source"
  expect_out "Error: Source file missing: " "install --update, source file missing"; expect_out "/docs/GLOSSARY.md" "install --update, source file missing"
  run bash "$i" -y "$t.fresh"
  expect_rc 1 "install, a managed file missing from the source"
  expect_out "Error: Source file missing: " "install, source file missing"; expect_out "/docs/GLOSSARY.md" "install, source file missing"
}

# Without ../CLAUDE.md next to it, the installer fetches its files with curl.
case_install_remote_source() {
  local d r t u; new_fixture d; r="$WORK/remote"; t="$WORK/remote-target"
  mkdir -p "$r"
  cp "$d/scripts/install-harness.sh" "$r/"
  u="$(file_url "$d")"
  run env HARNESS_SOURCE_BASE_URL="$u" bash "$r/install-harness.sh" -y "$t"
  expect_rc 0 "remote install"
  expect_out "Harness source: $u" "remote install"
  [ -f "$t/docs/HARNESS.md" ] || case_fail "remote install: docs/HARNESS.md is missing"
  grep -q 'HARNESS:BEGIN' "$t/CLAUDE.md" || case_fail "remote install: CLAUDE.md has no managed block"
  mv "$d/docs/GLOSSARY.md" "$d/glossary.orig"
  run env HARNESS_SOURCE_BASE_URL="$u" bash "$r/install-harness.sh" -y --update "$t"
  expect_rc 1 "remote install --update, a file missing from the source"
  expect_out "Error: Could not download $u/docs/GLOSSARY.md" "remote install --update, file missing"
  run env HARNESS_SOURCE_BASE_URL="$u" bash "$r/install-harness.sh" -y "$t.fresh"
  expect_rc 1 "remote install, a file missing from the source"
  expect_out "Error: Could not download $u/docs/GLOSSARY.md" "remote install, file missing"
  mv "$d/CLAUDE.md" "$d/claude.orig"
  run env HARNESS_SOURCE_BASE_URL="$u" bash "$r/install-harness.sh" -y "$t.fresh2"
  expect_rc 1 "remote install, CLAUDE.md missing from the source"
  expect_out "Error: Could not download $u/CLAUDE.md" "remote install, CLAUDE.md missing"
}

# Read from stdin (curl | bash -s), the installer has no file of its own, so
# the folder it runs in says nothing about a checkout: run from <project>/scripts
# of a harnessed project, it must still take its files from the pinned base.
case_install_piped_ignores_cwd_checkout() {
  local d p u w="piped from <project>/scripts"
  new_fixture d; slim_manifest "$d"
  new_repo p
  run bash "$d/scripts/install-harness.sh" --directory "$p" --yes
  expect_rc 0 "install-harness.sh (the project's first install)"
  [ -f "$p/CLAUDE.md" ] && [ -f "$p/docs/HARNESS.md" ] || case_fail "the project's first install left no CLAUDE.md or docs/HARNESS.md"
  printf 'piped-base-marker\n' >> "$d/scripts/README.md"
  u="$(file_url "$d")"
  run env HARNESS_SOURCE_BASE_URL="$u" bash -c 'cd "$1/scripts" && bash -s -- --directory "$1" --update --yes < "$2"' _ "$p" "$d/scripts/install-harness.sh"
  expect_rc 0 "install-harness.sh --update ($w)"
  expect_out "Harness source: $u" "install-harness.sh --update ($w)"
  expect_no_out "Harness source: $p" "install-harness.sh --update ($w)"
  grep -q 'piped-base-marker' "$p/scripts/README.md" || case_fail "install-harness.sh --update ($w): scripts/README.md is not the base's"
  # The reverse: run from a checkout file, it copies the checkout and never
  # reaches the base (a dead address here).
  run env HARNESS_SOURCE_BASE_URL="http://127.0.0.1:9/dead-base" bash -c 'cd "$1/scripts" && bash "$2" --directory "$1" --update --dry-run --yes' _ "$p" "$d/scripts/install-harness.sh"
  expect_rc 0 "install-harness.sh --update --dry-run (from a checkout file)"
  expect_out "Harness source: " "install-harness.sh --update --dry-run (from a checkout file)"
  expect_no_out "dead-base" "install-harness.sh --update --dry-run (from a checkout file)"
  expect_no_out "Harness source: $p" "install-harness.sh --update --dry-run (from a checkout file)"
  # On Windows, the checkout file named by a backslash drive path (as typed
  # from PowerShell or cmd) still names its checkout, not the current folder.
  if is_windows && command -v cygpath >/dev/null 2>&1; then
    w="$(cygpath -w "$d/scripts/install-harness.sh")"
    run env HARNESS_SOURCE_BASE_URL="http://127.0.0.1:9/dead-base" bash -c 'cd "$1/scripts" && bash "$2" --directory "$1" --update --dry-run --yes' _ "$p" "$w"
    expect_rc 0 "install-harness.sh --update --dry-run (a backslash drive path)"
    expect_no_out "dead-base" "install-harness.sh --update --dry-run (a backslash drive path)"
    # The installer prints the physical path (pwd -P).
    expect_out "Harness source: $(cd "$d" && pwd -P)" "install-harness.sh --update --dry-run (a backslash drive path)"
    # A relative backslash path, run from the checkout root, names it too.
    run env HARNESS_SOURCE_BASE_URL="http://127.0.0.1:9/dead-base" bash -c 'cd "$2" && bash "scripts\install-harness.sh" --directory "$1" --update --dry-run --yes' _ "$p" "$d"
    expect_rc 0 "install-harness.sh --update --dry-run (a relative backslash path)"
    expect_no_out "dead-base" "install-harness.sh --update --dry-run (a relative backslash path)"
    expect_out "Harness source: $(cd "$d" && pwd -P)" "install-harness.sh --update --dry-run (a relative backslash path)"
  fi
}
# --- US-042: scripts/scout-enrich.py ----------------------------------------------
# The payload fixtures under tests/fixtures/scout-enrich were captured from real
# `claude -p` sessions with the hook registered (see the story's ## Evidence);
# only the absolute project root is templated as __ROOT__.

# The interpreter scout-enrich.py runs under, or nothing when none is usable.
# What is on PATH is not it: on Windows these names are Microsoft Store
# app-execution aliases. `python3`/`python` are install stubs that print "Python
# was not found" and run nothing, and `py` is the real launcher but the alias
# itself fails intermittently with exit 126 ("Permission denied") — passing a
# version probe and then failing the very next call. So a candidate is resolved
# to `sys.executable` and that path is what the cases run. There is deliberately
# no env override: one would let a bad value turn every case `n/a`.
scout_py() {  # [<var>]: sets <var> to the interpreter, or prints it
  local _sp_b _sp_x=""
  # The first case to resolve it keeps it for the others: every launch of
  # Python is slow on Windows (US-090).
  if [ -s "$WORK/scout-py" ]; then IFS= read -r _sp_x < "$WORK/scout-py" || true; fi
  if [ -z "$_sp_x" ]; then
    for _sp_b in python3 py python; do
      command -v "$_sp_b" >/dev/null 2>&1 || continue
      if scout_py_exe "$_sp_b"; then _sp_x="$REPLY"; break; fi
    done
    [ -n "$_sp_x" ] || return 1
    printf '%s\n' "$_sp_x" > "$WORK/scout-py.$BASHPID"
    mv -f "$WORK/scout-py.$BASHPID" "$WORK/scout-py"
  fi
  if [ -n "${1:-}" ]; then printf -v "$1" '%s' "$_sp_x"; else printf '%s\n' "$_sp_x"; fi
}

# $1 = a name on PATH; sets REPLY to the real Python 3.9+ interpreter behind
# it. A failure to launch is retried, since the alias is flaky rather than
# absent; a too-old interpreter answers once and is rejected outright.
scout_py_exe() {
  local out i
  for i in 1 2 3; do
    out="$(exec "$1" -c 'import sys
print(sys.executable if sys.version_info >= (3, 9) else "OLD")' 2>/dev/null)" || continue
    [ -n "$out" ] || continue
    [ "$out" != "OLD" ] || return 1
    if is_windows; then REPLY="$(exec cygpath -u "$out")"; else REPLY="$out"; fi
    return 0
  done
  return 1
}

# Ends the case unless this machine can run the enrichment path at all.
scout_needs_deps() {  # $1 = interpreter
  "$1" -c 'import tree_sitter, tree_sitter_language_pack' >/dev/null 2>&1 \
    || not_applicable "tree-sitter-language-pack not installed"
  scout_has_grammars "$1" || not_applicable "tree-sitter grammars not downloaded (the command is at the top of scripts/scout-enrich.py)"
}

scout_has_grammars() {  # $1 = interpreter; never downloads
  [ "$("$1" "$ROOT/scripts/scout-enrich.py" --status 2>/dev/null | tr -d '\r')" = "active" ]
}

# $1 = directory; prints it as the body of a JSON string. On Windows that is the
# `C:/...` mixed form: Python accepts it as readily as `C:\...`, and it needs no
# backslash escaping, in JSON or in the sed replacement that substitutes it.
scout_json_root() {
  if is_windows; then cygpath -m "$1"; else printf '%s\n' "$1"; fi
}

# Fixture payload $2 of repo $1, with __ROOT__ resolved. Hit paths are stored as
# captured on Windows; elsewhere grep and the Grep tool emit `/`, so the
# separator is normalised to what this platform would really have produced.
scout_payload() {
  local fx="$1/tests/fixtures/scout-enrich"
  if is_windows; then
    sed "s|__ROOT__|$(scout_json_root "$fx")|g" "$fx/$2"
  else
    sed -e "s|__ROOT__|$(scout_json_root "$fx")|g" -e 's|src\\\\|src/|g' "$fx/$2"
  fi
}

# The hook's two streams are kept apart: stdout is the contract Claude Code
# reads, stderr only a diagnostic. scout_run* set OUT (stdout), ERR and RC
# through run_stdin: a no-op path exits without reading stdin.
# scout_run <interpreter> <repo> <payload-file> [VAR=value...]
scout_run() {
  local p="$1" d="$2" f="$3" payload; shift 3
  payload="$(scout_payload "$d" "$f")"
  run_stdin "$payload" env "$@" "$p" "$d/scripts/scout-enrich.py"
}

# scout_run_json <interpreter> <repo> <json>: same, for a hand-built payload.
scout_run_json() { run_stdin "$3" "$1" "$2/scripts/scout-enrich.py"; }

expect_noop() {  # $1 = what was run; OUT, ERR and RC already set
  expect_rc 0 "$1"
  [ "$(tr -d ' \n' <<< "$OUT")" = "{}" ] || case_fail "$1: expected {} on stdout, got: $OUT"
  expect_no_traceback "$1"
}

expect_no_traceback() {  # $1 = what was run; ERR already set
  if grep -qF 'Traceback' <<< "$ERR"; then case_fail "$1: traceback on stderr: $ERR"; fi
}

# AC2/AC5: the captured payloads produce the enclosing definitions. The Grep tool
# carries the hit text under `content`, Bash under `stdout`.
case_scout_enrich_real_payloads() {
  local d p; new_fixture d
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  scout_needs_deps "$p"

  scout_run "$p" "$d" payload-grep-tool.json
  expect_rc 0 "scout-enrich (captured Grep tool payload)"
  expect_out '"hookEventName": "PostToolUse"' "scout-enrich (captured Grep tool payload)"
  # The `src` prefix is left off: the Grep tool emits the platform's separator,
  # which is not what this case is about.
  expect_out "example.py:5-9 Parser/parse_token <- 5" "scout-enrich (captured Grep tool payload)"

  scout_run "$p" "$d" payload-bash-grep.json
  expect_rc 0 "scout-enrich (captured Bash grep payload)"
  expect_out "src/lexer.cpp:9-19 scanner/Lexer/next_token <- 9" "scout-enrich (captured Bash grep payload)"
}

# AC7: every declared language resolves the definition enclosing a hit. These are
# what a run produces: C and Go leave `target` at the top level (neither a
# receiver nor a C file has an enclosing type), C++ qualifies it with the
# namespace. A language whose grammar or node table regresses stops matching.
case_scout_enrich_languages() {
  local d p root want file got
  new_fixture d
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  scout_needs_deps "$p"
  root="$(scout_json_root "$d/tests/fixtures/scout-enrich")"

  while IFS= read -r want; do
    file="${want%%:*}"
    got="$(grep -n 'target' "$d/tests/fixtures/scout-enrich/langs/$file" | head -1)"
    scout_run_json "$p" "$d" "$(printf '{"hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"grep -rn target langs"},"tool_response":{"stdout":"langs/%s"},"cwd":"%s"}' \
      "$file:$got" "$root")"
    expect_rc 0 "scout-enrich (language $file)"
    expect_out "langs/$want <- ${got%%:*}" "scout-enrich (language $file)"
  done <<'EOF'
Holder.cs:5-8 Holder/target
Holder.java:2-4 Holder/target
Holder.kt:4-6 Holder/target
holder.c:3-5 target
holder.cpp:4-4 app/Holder/target
holder.go:5-7 target
holder.js:2-4 Holder/target
holder.php:3-5 Holder/target
holder.py:2-3 Holder/target
holder.rb:2-4 Holder/target
holder.rs:6-8 Holder/target
holder.ts:2-4 Holder/target
EOF
}

# AC6, both halves of the budget invariant. MAX_NEW_FILES caps the files one
# invocation parses: the 12 language fixtures are two past it, so at most 10
# reach the summary. MAX_SYMBOLS caps the summary itself, which needs a hit list
# longer than 30 in few enough files that the file budget is not what cuts it —
# one generated file with 40 defs.
case_scout_enrich_budget() {
  local d p root hits n many; new_fixture d
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  scout_needs_deps "$p"
  root="$(scout_json_root "$d/tests/fixtures/scout-enrich")"
  hits="$(cd "$d/tests/fixtures/scout-enrich" && grep -rn 'target' langs | sed 's/$/\\n/' | tr -d '\n')"
  n="$(grep -c 'target' <<< "$(cd "$d/tests/fixtures/scout-enrich" && grep -rn 'target' langs)")"
  [ "$n" -ge 12 ] || case_fail "fixture: expected hits in 12+ files, got $n"

  scout_run_json "$p" "$d" "$(printf '{"hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"grep -rn target langs"},"tool_response":{"stdout":"%s"},"cwd":"%s"}' \
    "$hits" "$root")"
  expect_rc 0 "MAX_NEW_FILES=10 (12 files in one hit list)"
  n="$(grep -oE 'langs/[A-Za-z_.]+:[0-9]+-[0-9]+' <<< "$OUT" | sort -u | wc -l)"
  [ "$n" -gt 0 ] || case_fail "MAX_NEW_FILES=10: nothing was enriched at all; output: $OUT"
  [ "$n" -le 10 ] || case_fail "MAX_NEW_FILES=10: $n files reached the summary; output: $OUT"

  many="$d/tests/fixtures/scout-enrich/many.py"
  seq 0 39 | while read -r i; do printf 'def target_%02d():\n    return %d\n' "$i" "$i"; done > "$many"
  hits="$(seq 0 39 | while read -r i; do printf 'many.py:%d:def target_%02d():\n' "$((i * 2 + 1))" "$i"; done \
    | sed 's/$/\\n/' | tr -d '\n')"

  scout_run_json "$p" "$d" "$(printf '{"hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"grep -rn target_ ."},"tool_response":{"stdout":"%s"},"cwd":"%s"}' \
    "$hits" "$root")"
  expect_rc 0 "MAX_SYMBOLS=30 (40 symbols in one file)"
  n="$(grep -oE 'many\.py:[0-9]+-[0-9]+ target_[0-9]+' <<< "$OUT" | sort -u | wc -l)"
  [ "$n" -gt 0 ] || case_fail "MAX_SYMBOLS=30: nothing was enriched at all; output: $OUT"
  [ "$n" -le 30 ] || case_fail "MAX_SYMBOLS=30: $n symbols reached the summary; output: $OUT"
}

# AC5 / the Kotlin `[INVARIANT]`: all four declared node types resolve, not just
# `class_declaration` and `function_declaration`. src/models.kt holds a hit
# inside an `interface` and one inside an `object` for exactly this.
case_scout_enrich_kotlin_declarations() {
  local d p root want; new_fixture d
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  scout_needs_deps "$p"
  root="$(scout_json_root "$d/tests/fixtures/scout-enrich")"

  scout_run_json "$p" "$d" "$(printf '{"hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"grep -rn fun src"},"tool_response":{"stdout":"src/models.kt:4:    fun findById(id: Long): T?\\nsrc/models.kt:26:    fun get(id: Long): User? = cache[id]\\nsrc/models.kt:9:    override fun findById(id: Long): User? {"},"cwd":"%s"}' \
    "$root")"
  expect_rc 0 "scout-enrich (Kotlin declaration kinds)"
  while IFS= read -r want; do
    expect_out "$want" "scout-enrich (Kotlin declaration kinds)"
  done <<'EOF'
src/models.kt:4-4 Repository/findById <- 4
src/models.kt:26-26 UserCache/get <- 26
src/models.kt:9-11 UserRepository/findById <- 9
EOF
}

# AC3/AC4 and the US-042 rework: every degraded path prints {} and exits 0,
# including the hostile value that used to raise ValueError at import time.
case_scout_enrich_degrades() {
  local d p stub; new_fixture d
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  mkdir -p "$d/stub"
  printf 'raise ImportError("no language pack here")\n' > "$d/stub/tree_sitter_language_pack.py"
  stub="$d/stub"
  if is_windows; then stub="$(cygpath -w "$stub")"; fi

  scout_run "$p" "$d" payload-bash-grep.json SCOUT_ENRICH=off
  expect_noop "SCOUT_ENRICH=off"

  scout_run "$p" "$d" payload-bash-grep.json "PYTHONPATH=$stub"
  expect_noop "tree-sitter-language-pack raising ImportError"

  # The budget is a literal now, so this name is read nowhere and must not crash.
  scout_run "$p" "$d" payload-bash-grep.json SCOUT_ENRICH_MAX_FILES=abc
  expect_rc 0 "SCOUT_ENRICH_MAX_FILES=abc (the removed knob)"
  expect_no_traceback "SCOUT_ENRICH_MAX_FILES=abc (the removed knob)"
  if scout_has_grammars "$p"; then
    expect_out 'scanner/Lexer/next_token' "SCOUT_ENRICH_MAX_FILES=abc (the removed knob)"
  fi

  scout_run_json "$p" "$d" "$(printf '{"hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"ls -la"},"tool_response":{"stdout":"total 0"},"cwd":"%s"}' \
    "$(scout_json_root "$d")")"
  expect_noop "a Bash command that is not a search"

  scout_run_json "$p" "$d" 'not json at all'
  expect_noop "stdin that is not JSON"

  scout_run_json "$p" "$d" "$(printf '{"hook_event_name":"PreToolUse","tool_name":"Grep","tool_input":{"pattern":"x"},"tool_response":{"content":"src/example.py:5:x"},"cwd":"%s"}' \
    "$(scout_json_root "$d/tests/fixtures/scout-enrich")")"
  expect_noop "a hook event other than PostToolUse"
}

# The message trace of this file fails a run, in a copy that runs one case
# traced: a message no case prints, a listed message a case prints, and an
# entry of either list that names nothing.
#
# Both nested runs run one case added to the copy for them, the cheapest that
# prints a listed message: new-story.sh refusing an ID before it reads a file,
# with no fixture (US-092). A run of one case builds no template.
case_trace_check_fails() {
  local d n
  new_fixture d
  sed -i '1a if false; then fail "zz never printed"; fi' "$d/scripts/new-story.sh"
  # shellcheck disable=SC2016  # the added case's $BASE expands in the nested run
  sed -i -e '/^UNTESTED_MESSAGES=($/a "new-story.sh|should look like US-001"\n"new-story.sh|no such message text qq"' \
    -e '/^WINDOWS_ONLY_MESSAGES=($/a "new-story.sh|no such windows text qq"' \
    -e '/^ALL_CASES=($/i case_trace_probe() { run bash "$BASE/scripts/new-story.sh" US960 demo; expect_rc 1 "new-story.sh US960"; expect_out "should look like US-001" "new-story.sh US960"; }' \
    "$d/tests/run.sh"
  n="$(grep -n 'should look like US-001' "$d/scripts/new-story.sh" | cut -d: -f1)"
  run env -u BASH_ENV -u TESTS_TRACE_DIR -u TESTS_TIMES TESTS_TRACE=1 TESTS_ONLY=trace_probe bash "$d/tests/run.sh"
  expect_rc 1 "traced run with broken message lists"
  expect_out "ok: trace_probe" "traced run"
  expect_out "FAIL: message trace: scripts/new-story.sh:2: no case prints this message" "traced run, unlisted message"
  expect_out "zz never printed" "traced run, unlisted message text"
  expect_out "FAIL: message trace: scripts/new-story.sh:$n is printed by a case now" "traced run, listed message printed"
  expect_out 'UNTESTED_MESSAGES entry "new-story.sh|no such message text qq" names no untested message' "traced run, stale entry"
  expect_out 'WINDOWS_ONLY_MESSAGES entry "new-story.sh|no such windows text qq" names no message' "traced run, stale Windows entry"
  expect_out "but the message trace found" "traced run, summary"
  # Any case serves here, so the cheapest one (US-085).
  run env -u BASH_ENV -u TESTS_TRACE_DIR -u TESTS_TIMES TESTS_ONLY=trace_probe bash "$d/tests/run.sh"
  expect_rc 0 "untraced run of one case"
  expect_out "ok: trace_probe" "untraced run of one case"
  expect_no_out "message trace" "untraced run of one case"
}

# scout_hits <interpreter> <repo> <command> <stdout as JSON text>: a Bash search
# run in the fixture folder.
scout_hits() {
  scout_run_json "$1" "$2" "$(printf '{"hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"%s"},"tool_response":{"stdout":"%s"},"cwd":"%s"}' \
    "$3" "$4" "$(scout_json_root "$2/tests/fixtures/scout-enrich")")"
}

# Two definitions with one name keep their own ranges, so every hit line lies
# inside the range it is printed with.
case_scout_enrich_same_name() {
  local d p; new_fixture d
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  scout_needs_deps "$p"
  printf 'class O {\n  void f(int a) {\n    a++;\n  }\n  void f(String s) {\n    s.trim();\n  }\n}\n' > "$d/tests/fixtures/scout-enrich/O.java"
  scout_hits "$p" "$d" "grep -rn x ." 'O.java:3:    a++;\nO.java:6:    s.trim();'
  expect_rc 0 "scout-enrich (Java overloads)"
  expect_out "O.java:2-4 O/f <- 3" "scout-enrich (Java overloads)"
  expect_out "O.java:5-7 O/f <- 6" "scout-enrich (Java overloads)"
}

# A non-ASCII path (the payload is UTF-8 whatever the system's code page is), a
# .kts and a .tsx file, and a search in one file, whose output carries no path.
case_scout_enrich_targets() {
  local d p fx; new_fixture d; fx="$d/tests/fixtures/scout-enrich"
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  scout_needs_deps "$p"
  cp "$fx/langs/holder.py" "$fx/đọc.py"; cp "$fx/langs/Holder.kt" "$fx/build.kts"
  cp "$fx/langs/holder.ts" "$fx/view.tsx"
  scout_hits "$p" "$d" "grep -rn target ." 'đọc.py:2:x\nbuild.kts:4:x\nview.tsx:2:x'
  expect_rc 0 "scout-enrich (non-ASCII path, .kts)"
  # json.dumps escapes the two letters.
  expect_out '\u0111\u1ecdc.py:2-3 Holder/target <- 2' "scout-enrich (non-ASCII path)"
  expect_out "build.kts:4-6 Holder/target <- 4" "scout-enrich (.kts)"
  expect_out "view.tsx:2-4 Holder/target <- 2" "scout-enrich (.tsx)"
  scout_hits "$p" "$d" "grep -n target langs/holder.py" '2:x'
  expect_rc 0 "scout-enrich (search in one file)"
  expect_out "langs/holder.py:2-3 Holder/target <- 2" "scout-enrich (search in one file)"
}

# Hits given as absolute paths, in every form the system writes them; a path
# outside the project is left out.
case_scout_enrich_absolute_paths() {
  local d p r fx; new_fixture d; fx="$d/tests/fixtures/scout-enrich"
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  scout_needs_deps "$p"
  r="$(scout_json_root "$fx")"
  cp -R "$fx/langs" "$fx-other"
  scout_hits "$p" "$d" "grep -rn target ." "$r/langs/holder.py:2:x\\n$r-other/holder.rb:2:x"
  expect_rc 0 "scout-enrich (absolute path)"
  expect_out "holder.py:2-3 Holder/target <- 2" "scout-enrich (absolute path)"
  expect_no_out "holder.rb" "scout-enrich (path outside the project)"
  is_windows || return 0
  r="$(cygpath -w "$fx")"
  scout_hits "$p" "$d" "grep -rn target ." "${r//\\/\\\\}\\\\langs\\\\holder.py:2:x"
  expect_out "holder.py:2-3 Holder/target <- 2" "scout-enrich (absolute path with backslashes)"
  r="$(cygpath -m "$fx")"; r="/${r%%:*}/${r#*:/}"
  scout_hits "$p" "$d" "grep -rn target ." "$r/langs/holder.py:2:x"
  expect_out "holder.py:2-3 Holder/target <- 2" "scout-enrich (Git Bash absolute path)"
  scout_hits "$p" "$d" "grep -n target $r/langs/holder.py" "2:x"
  expect_out "holder.py:2-3 Holder/target <- 2" "scout-enrich (one file, Git Bash absolute path)"
}

# TypeScript namespaces and Ruby methods outside a class.
case_scout_enrich_top_level() {
  local d p fx ext; new_fixture d; fx="$d/tests/fixtures/scout-enrich"
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  scout_needs_deps "$p"
  printf 'def top(x)\n  x + 1\nend\n' > "$fx/top.rb"
  for ext in ts tsx; do
    printf 'namespace Outer {\n  export function f() {\n    g();\n  }\n}\nmodule Old {\n  export function h() {\n    g();\n  }\n}\nabstract class Base {\n  run() {\n    g();\n  }\n}\n' > "$fx/ns.$ext"
    scout_hits "$p" "$d" "grep -rn g ." "ns.$ext:3:x\\nns.$ext:8:x\\nns.$ext:13:x"
    expect_rc 0 "scout-enrich (.$ext namespaces)"
    expect_out "ns.$ext:2-4 Outer/f <- 3" "scout-enrich (.$ext namespace)"
    expect_out "ns.$ext:7-9 Old/h <- 8" "scout-enrich (.$ext module)"
    expect_out "ns.$ext:12-14 Base/run <- 13" "scout-enrich (.$ext abstract class)"
  done
  for ext in js ts tsx; do
    printf 'const f = async () => {\n  g();\n};\nlet h = function () {\n  g();\n};\nclass A {\n  k = () => {\n    g();\n  };\n}\nconst v = [\n  g(),\n];\nfunction outer() {\n  const w = g(\n    1);\n}\n' > "$fx/var.$ext"
    scout_hits "$p" "$d" "grep -rn g ." "var.$ext:2:x\nvar.$ext:5:x\nvar.$ext:9:x\nvar.$ext:13:x\nvar.$ext:17:x"
    expect_out "var.$ext:1-3 f <- 2" "scout-enrich (.$ext arrow function in a variable)"
    expect_out "var.$ext:4-6 h <- 5" "scout-enrich (.$ext function in a variable)"
    expect_out "var.$ext:8-10 A/k <- 9" "scout-enrich (.$ext arrow function in a class field)"
    expect_out "var.$ext:15-18 outer <- 17" "scout-enrich (.$ext variable that holds no function)"
    case "$OUT" in *"<- 13"*) case_fail "scout-enrich named a variable that holds no function: $OUT" ;; esac
  done
  scout_hits "$p" "$d" "grep -rn x ." "top.rb:2:x"
  expect_out "top.rb:1-3 top <- 2" "scout-enrich (top-level Ruby method)"
}

# A machine with the pack but without grammars: {} and nothing is downloaded.
case_scout_enrich_never_downloads() {
  local d p c w; new_fixture d
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  "$p" -c 'import tree_sitter, tree_sitter_language_pack' >/dev/null 2>&1 \
    || not_applicable "tree-sitter-language-pack not installed"
  c="$(mktemp -d "$WORK/cache.XXXXXX")"; w="$c"
  if is_windows; then w="$(cygpath -w "$c")"; fi
  scout_run "$p" "$d" payload-bash-grep.json "TREE_SITTER_LANGUAGE_PACK_CACHE_DIR=$w"
  expect_noop "scout-enrich (no grammars on this machine)"
  grep -qF 'no cpp grammar on this machine' <<< "$ERR" || case_fail "no grammars: expected the reason on stderr, got: $ERR"
  [ -z "$(find "$c" -type f -size +100k)" ] || case_fail "no grammars: the hook downloaded $(find "$c" -type f -size +100k | head -1)"
}

# --- US-046: install-harness.sh --with-scout ------------------------------------

# scout_stub <folder> <name> <exit code> <output>: a python stand-in that logs its call.
scout_stub() {
  printf '#!/usr/bin/env bash\ncat >/dev/null\nprintf "%%s\\n" "%s" >> "%s/calls"\nprintf "%%s\\n" %q\necho noise >&2\nexit %s\n' "$2" "$1" "$4" "$3" > "$1/$2"
  chmod +x "$1/$2"
}

case_scout_hook_wrapper() {
  local d s cmd calls; new_fixture d; s="$(mktemp -d "$WORK/stub.XXXXXX")"
  # Each stub adds a line to $s/calls: emptied before each run, not removed, and
  # counted by bash (no rm or wc per run).
  hook() {  # $1 = tool, $2 = its command as JSON text, rest = environment
    printf '{"tool_name":"%s","tool_input":{"command":"%s"},"tool_response":{"stdout":"target organ"}}' "$1" "$2" > "$s/in"
    : > "$s/calls"
    if [ "$#" -gt 2 ]; then
      run env PATH="$s:$PATH" "${@:3}" bash "$d/scripts/scout-hook.sh" < "$s/in"
    else
      PATH="$s:$PATH" run bash "$d/scripts/scout-hook.sh" < "$s/in"
    fi
    expect_rc 0 "scout-hook.sh ($1: $2)"
  }
  for cmd in python3 python py; do scout_stub "$s" "$cmd" 0 '{"a": 1}'; done
  for cmd in 'grep -n x y' 'cat f | rg x' 'cd a\nrg x' 'cd a\n\tegrep x' '/usr/bin/fgrep x' 'git grep x'; do
    hook Bash "$cmd"
    [ "$OUT" = '{"a": 1}' ] || case_fail "scout-hook.sh ($cmd): expected the script's JSON, got: $OUT"
    mapfile -t calls < "$s/calls"
    [ "${#calls[@]}" -eq 1 ] || case_fail "scout-hook.sh ($cmd): more than one interpreter ran"
  done
  hook Grep ''
  [ "$OUT" = '{"a": 1}' ] || case_fail "scout-hook.sh (Grep tool): expected the script's JSON, got: $OUT"
  for cmd in 'ls -la' 'cargo test' 'echo pgrep_x'; do
    hook Bash "$cmd"
    [ -z "$OUT" ] && [ ! -s "$s/calls" ] || case_fail "scout-hook.sh ($cmd): not a search, but Python ran or it printed: $OUT"
  done
  # The Windows launcher downloads a Python when there is none, unless told not to.
  for cmd in python3 python py; do
    cat > "$s/$cmd" <<'EOF'
#!/usr/bin/env bash
cat >/dev/null
printf '{"install": "%s"}' "${PYTHON_MANAGER_AUTOMATIC_INSTALL:-}"
EOF
  done
  hook Bash 'grep x'
  [ "$OUT" = '{"install": "false"}' ] || case_fail "scout-hook.sh lets the Windows launcher install Python, got: $OUT"
  for cmd in python3 python py; do scout_stub "$s" "$cmd" 0 '{"a": 1}'; done
  hook Bash 'grep x' SCOUT_ENRICH=off
  [ -z "$OUT" ] && [ ! -s "$s/calls" ] || case_fail "scout-hook.sh with SCOUT_ENRICH=off started Python or printed: $OUT"
  # Only the last name works, as with the Windows Store aliases.
  scout_stub "$s" python3 49 'Python was not found'; scout_stub "$s" py 0 'Python 2 text'
  hook Bash 'grep x'
  [ "$OUT" = '{"a": 1}' ] || case_fail "scout-hook.sh did not go on to a working interpreter, got: $OUT"
  for cmd in python3 python py; do scout_stub "$s" "$cmd" 1 '{"a": 1}'; done
  hook Bash 'grep x'
  [ -z "$OUT" ] || case_fail "scout-hook.sh without a working Python printed: $OUT"
  for cmd in python3 python py; do scout_stub "$s" "$cmd" 0 '{}'; done
  hook Bash 'grep x'
  [ -z "$OUT" ] || case_fail "scout-hook.sh with nothing to add printed: $OUT"
  # A Python that stops before it has read a long payload, with SIGPIPE ignored.
  for cmd in python3 python py; do printf '#!/usr/bin/env bash\nexit 1\n' > "$s/$cmd"; done
  { printf '{"tool_name":"Grep","x":"'; head -c 400000 /dev/zero | tr '\0' x; printf '"}'; } > "$s/in"
  trap '' PIPE
  PATH="$s:$PATH" run bash "$d/scripts/scout-hook.sh" < "$s/in"
  trap - PIPE
  expect_rc 0 "scout-hook.sh (long payload, Python stops early)"
  [ -z "$OUT" ] || case_fail "scout-hook.sh (long payload, Python stops early) printed: $OUT"
}

# scout_install <fixture> <target> [option...]
scout_install() {
  run bash "$1/scripts/install-harness.sh" --directory "$2" --yes "${@:3}"
}

# mk_installed_repo <fixture>: a new repo holding a plain install from
# <fixture> after slim_manifest, committed as "before"; prints its path. Every
# such fixture installs the same files, so the template's copy serves any.
mk_installed_repo() {
  local t
  if tpl_src installed; then
    new_path repo; t="$REPLY"; cp -R "${TPL_SRC%$'\n'}" "$t"
  else
    new_repo t
    scout_install "$1" "$t"
    expect_rc 0 "install into a new repo (fixture)"
    git -C "$t" add -A; gcommit "$t" before
  fi
  printf '%s\n' "$t"
}

# Every other byte of settings.json stays, and the entry is there once.
case_scout_install_merge() {
  local d t p i f pairs=(); new_fixture d; slim_manifest "$d"
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  mkdir -p "$WORK/set" "$WORK/set.merged"
  printf '{}' > "$WORK/set/empty"
  printf '{"model": "x", "n": 1.50, "u": "\\u0111 đ"}' > "$WORK/set/one-line"
  printf '{\n    "permissions": {"allow": ["Bash(ls:*)",   "Read"]},\n    "hooks": {\n        "PostToolUse": [\n            {"matcher": "Edit", "hooks": [{"type": "command", "command": "echo ]}"}]}\n        ],\n        "Stop": []\n    }\n}\n' > "$WORK/set/others"
  printf '{\r\n\t"hooks": {\r\n\t\t"Stop": []\r\n\t},\r\n\t"z": 1\r\n}\r\n' > "$WORK/set/crlf-tabs"
  printf '{\n  "hooks": {},\n  "a": 1\n}\n' > "$WORK/set/empty-hooks"
  printf '{\n  "hooks": {\n    "PostToolUse": []\n  }\n}' > "$WORK/set/empty-list"
  printf '\xef\xbb\xbf{\n  "a": [1, 2]\n}\n' > "$WORK/set/bom"
  for i in "$WORK"/set/*; do
    new_repo t; f="$t/.claude/settings.json"; mkdir -p "$t/.claude"; cp "$i" "$f"
    scout_install "$d" "$t" --with-scout
    expect_rc 0 "--with-scout (settings: ${i##*/})"
    expect_out "merged   .claude/settings.json (added the scout hook, backup: .harness-backup/" "--with-scout (settings: ${i##*/})"
    cmp -s "$i" "$t"/.harness-backup/*/.claude/settings.json || case_fail "--with-scout (settings: ${i##*/}): no backup of the old file"
    cp "$f" "$WORK/set.merged/${i##*/}"; pairs+=("$i" "$WORK/set.merged/${i##*/}")
    scout_install "$d" "$t" --merge --with-scout
    expect_rc 0 "--with-scout, second run (settings: ${i##*/})"
    expect_out "skip     .claude/settings.json (scout hook already registered)" "--with-scout, second run (settings: ${i##*/})"
    cmp -s "$f" "$WORK/set.merged/${i##*/}" || case_fail "--with-scout, second run changed settings.json (settings: ${i##*/})"
  done
  # Each merged file as the first run left it; one Python for all (US-085).
  run "$p" - "${pairs[@]}" <<'PY'
import json, os, sys
def check(old_path, new_path):
    old, new = (open(p, "rb").read() for p in (old_path, new_path))
    if not any(new.startswith(old[:k]) and new.endswith(old[k:]) for k in range(len(old) + 1)):
        return "existing text changed"
    if b"\r\n" in old and b"\n" in new.replace(b"\r\n", b""):
        return "line endings mixed"
    a, b = (json.loads(x.decode("utf-8-sig")) for x in (old, new))
    entry = b["hooks"]["PostToolUse"].pop()
    hook = {"type": "command", "shell": "bash", "timeout": 10,
            "command": 'f="${CLAUDE_PROJECT_DIR}/scripts/scout-hook.sh"; [ ! -f "$f" ] || bash "$f"'}
    a.setdefault("hooks", {}).setdefault("PostToolUse", [])
    if a != b:
        return "other content changed"
    layout = {"others": b'\n            {\n                "matcher"', "crlf-tabs": b'\r\n\t\t"PostToolUse": [\r\n\t\t\t{'}
    if layout.get(os.path.basename(old_path), b"") not in new:
        return "the entry does not follow the file's indentation"
    if entry != {"matcher": "Grep|Bash", "hooks": [hook]}:
        return "wrong entry: %s" % entry
args = sys.argv[1:]
bad = ["%s: %s" % (os.path.basename(o), e) for o, n in zip(args[::2], args[1::2]) for e in [check(o, n)] if e]
print("checked %d" % (len(args) // 2))
sys.exit("; ".join(bad) if bad else 0)
PY
  expect_rc 0 "the merged files"
  expect_out "checked $(( ${#pairs[@]} / 2 ))" "the merged files"
}

# A refusal comes before the first write.
case_scout_install_refusals() {
  local d t s f name text want; new_fixture d; slim_manifest "$d"
  scout_py _ || not_applicable "no Python 3.9+ on PATH"
  refused() {  # $1 = what, $2 = message, rest = environment
    [ ! -e "$t.before" ] || rm -rf "$t.before"
    cp -R "$t" "$t.before"
    if [ "$#" -gt 2 ]; then
      run env "${@:3}" bash "$d/scripts/install-harness.sh" --directory "$t" --yes --with-scout
    else
      run bash "$d/scripts/install-harness.sh" --directory "$t" --yes --with-scout
    fi
    expect_rc 1 "--with-scout ($1)"
    expect_out "$2" "--with-scout ($1)"
    expect_out "Nothing was written." "--with-scout ($1)"
    diff -r "$t.before" "$t" >/dev/null || case_fail "--with-scout ($1): the refused run changed the target"
  }
  while IFS='|' read -r name text want; do
    new_repo t; mkdir -p "$t/.claude"
    printf '%b' "$text" > "$t/.claude/settings.json"
    refused "$name" "cannot add its entry to .claude/settings.json: $want"
  done <<'EOF_CASES'
empty file||it is not valid JSON
comment|{\n  // mine\n  "a": 1\n}|it is not valid JSON
not UTF-8|{"a": "\0351"}|it is not valid JSON
repeated key|{"hooks": {}, "hooks": {"Stop": []}}|the key "hooks" is there twice
a list|[]|it does not hold a JSON object
hooks is a list|{"hooks": []}|"hooks" is not an object
PostToolUse is an object|{"hooks": {"PostToolUse": {}}}|"hooks.PostToolUse" is not a list
EOF_CASES
  new_repo t; mkdir -p "$t/.claude"; printf '{}\n' > "$t/.claude/settings.json"; chmod a-w "$t/.claude/settings.json"
  if [ "$(id -u)" != 0 ]; then refused "read-only" "cannot add its entry to .claude/settings.json: it cannot be read and written"; fi
  new_repo t; printf 'x\n' > "$t/.claude"
  refused ".claude is a file" ".claude in the target is not a folder that can be written"
  s="$(mktemp -d "$WORK/stub.XXXXXX")"
  for f in python3 python py; do
    cat > "$s/$f" <<EOF
#!/usr/bin/env bash
[ "\${PYTHON_MANAGER_AUTOMATIC_INSTALL:-}" = false ] || echo "$f" >> "$s/installs"
exit 49
EOF
    chmod +x "$s/$f"
  done
  new_repo t
  refused "no working Python" "needs Python 3.9 or newer" "PATH=$s:$PATH"
  [ ! -e "$s/installs" ] || case_fail "--with-scout lets the Windows launcher install Python"
  for f in python3 python py; do scout_stub "$s" "$f" 0 old; done
  refused "an old Python" "needs Python 3.9 or newer" "PATH=$s:$PATH"
  run env PATH="$s:$PATH" bash "$d/scripts/install-harness.sh" --directory "$t.new" --yes --with-scout
  expect_rc 1 "--with-scout (an old Python, new folder)"
  [ ! -e "$t.new" ] || case_fail "--with-scout: the refused run created the target folder"
  mkdir -p "$t/.claude"; printf '{}\n' > "$WORK/linked.json"
  MSYS=winsymlinks:sys ln -s "$WORK/linked.json" "$t/.claude/settings.json"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --yes --with-scout
  expect_rc 1 "--with-scout (settings.json is a link)"
  expect_out ".claude or .claude/settings.json is a link" "--with-scout (settings.json is a link)"
  new_repo t; mkdir "$WORK/shared"
  MSYS=winsymlinks:sys ln -s "$WORK/shared" "$t/.claude"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --yes --with-scout
  expect_rc 1 "--with-scout (.claude is a link)"
  [ -z "$(ls -A "$WORK/shared")" ] || case_fail "--with-scout wrote through a linked .claude folder"
  [ ! -e "$t/docs" ] && [ "$(cat "$WORK/linked.json")" = "{}" ] || case_fail "--with-scout wrote through or next to a linked settings.json"
}

case_scout_install_modes() {
  local d t r mode args f n; new_fixture d; slim_manifest "$d"
  scout_py _ || not_applicable "no Python 3.9+ on PATH"
  # has <file> <regex> [<count>]: true when <count> lines (default: any) of the
  # file match, as grep -c counts them, read by bash instead of a grep; false
  # for a file that cannot be read, as grep is.
  has() {
    local line; n=0
    [ -f "$1" ] && [ -r "$1" ] || return 1
    while IFS= read -r line || [ -n "$line" ]; do
      if [[ "$line" =~ $2 ]]; then n=$((n + 1)); fi
    done < "$1"
    if [ -n "${3:-}" ]; then [ "$n" -eq "$3" ]; else [ "$n" -gt 0 ]; fi
  }
  # Without the option: no file, no word.
  new_repo t
  for mode in "" --merge --update; do
    read -r -a args <<< "$mode"
    scout_install "$d" "$t" "${args[@]}"
    expect_rc 0 "install ${mode:-(new)} without --with-scout"
    expect_no_out "scout" "install ${mode:-(new)} without --with-scout"
    expect_no_out "Scout" "install ${mode:-(new)} without --with-scout"
    if [ -e "$t/.claude/settings.json" ] || [ -e "$t/scripts/scout-hook.sh" ] || [ -e "$t/scripts/scout-enrich.py" ] || has "$t/.gitattributes" scout; then
      case_fail "install ${mode:-(new)} without --with-scout left something of the scout hook"
    fi
  done
  # With it, in every mode; the dry run of each first.
  for mode in "" --merge --override --force --update; do
    case "$mode" in  # --force alone refuses a target with docs/
      ""|--force) new_repo t; gcommit "$t" before --allow-empty ;;
      *) t="$(mk_installed_repo "$d")" ;;
    esac
    read -r -a args <<< "$mode"
    scout_install "$d" "$t" "${args[@]}" --with-scout --dry-run
    expect_rc 0 "install $mode --with-scout --dry-run"
    expect_out "create   scripts/scout-hook.sh" "install $mode --with-scout --dry-run"
    expect_out "create   .claude/settings.json" "install $mode --with-scout --dry-run"
    expect_no_out "Scout hook:" "install $mode --with-scout --dry-run"
    [ -z "$(git -C "$t" status --porcelain)" ] || case_fail "install $mode --with-scout --dry-run wrote files"
    scout_install "$d" "$t" "${args[@]}" --with-scout
    expect_rc 0 "install $mode --with-scout"
    expect_out "Scout hook: " "install $mode --with-scout"
    for f in scripts/scout-enrich.py scripts/scout-hook.sh; do
      cmp -s "$d/$f" "$t/$f" || case_fail "install $mode --with-scout did not install $f"
    done
    has "$t/.claude/settings.json" 'scripts/scout-hook.sh' 1 || case_fail "install $mode --with-scout: the hook is not registered once"
    has "$t/.gitattributes" '^/scripts/scout-hook.sh text eol=lf$' || case_fail "install $mode --with-scout: no LF rule for scout-hook.sh"
  done
  # An existing registration is only reported in a dry run of a merge.
  printf '{"a": 1}' > "$t/.claude/settings.json"
  scout_install "$d" "$t" --update --with-scout --dry-run
  expect_out "merge    .claude/settings.json (add the scout hook" "--update --with-scout --dry-run, own settings"
  [ "$(cat "$t/.claude/settings.json")" = '{"a": 1}' ] || case_fail "--with-scout --dry-run changed settings.json"
  # --update alone: refreshes the files, leaves settings.json, keeps the LF rule.
  printf '# old\n' >> "$t/scripts/scout-hook.sh"; printf '# old\n' >> "$t/scripts/scout-enrich.py"
  scout_install "$d" "$t" --merge
  expect_rc 0 "--merge where scout is installed"
  has "$t/scripts/scout-hook.sh" '^# old$' || case_fail "--merge replaced an installed scout file"
  has "$t/.gitattributes" 'scout-hook.sh' || case_fail "--merge dropped the LF rule of an installed scout hook"
  scout_install "$d" "$t" --update
  expect_rc 0 "--update where scout is installed"
  for f in scripts/scout-enrich.py scripts/scout-hook.sh; do
    cmp -s "$d/$f" "$t/$f" || case_fail "--update did not refresh $f"
  done
  [ "$(cat "$t/.claude/settings.json")" = '{"a": 1}' ] || case_fail "--update registered the hook again without --with-scout"
  # From a download.
  r="$(mktemp -d "$WORK/remote.XXXXXX")"; cp "$d/scripts/install-harness.sh" "$r/"; new_repo t
  run env HARNESS_SOURCE_BASE_URL="$(file_url "$d")" bash "$r/install-harness.sh" --directory "$t" --yes --with-scout
  expect_rc 0 "remote install --with-scout"
  cmp -s "$d/scripts/scout-enrich.py" "$t/scripts/scout-enrich.py" || case_fail "remote install --with-scout did not install scout-enrich.py"
  [ -x "$t/scripts/scout-hook.sh" ] || case_fail "remote install --with-scout: scout-hook.sh is missing or not executable"
  has "$t/.claude/settings.json" scout-hook || case_fail "remote install --with-scout did not register the hook"
}

# The command as registered, in a folder with a space in its name.
case_scout_registered_command() {
  local d t p s c; new_fixture d; slim_manifest "$d"
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  t="$WORK/my project"; mkdir -p "$t"
  scout_install "$d" "$t" --with-scout
  expect_rc 0 "--with-scout (folder with a space)"
  c="$(exec "$p" -c 'import json, sys
print(json.load(open(sys.argv[1]))["hooks"]["PostToolUse"][0]["hooks"][0]["command"])' "$t/.claude/settings.json")"
  c="${c//$'\r'/}"; c="${c%"${c##*[!$'\n']}"}"  # as tr -d '\r' in the $( ) left it
  s="$(mktemp -d "$WORK/stub.XXXXXX")"
  for p in python3 python py; do scout_stub "$s" "$p" 0 '{"a": 1}'; done
  printf '{"tool_name":"Grep"}' > "$s/in"
  registered() { run env PATH="$s:$PATH" CLAUDE_PROJECT_DIR="$t" sh -c "$c < \"\$0\"" "$s/in"; }
  registered
  expect_rc 0 "the registered command"
  [ "$OUT" = '{"a": 1}' ] || case_fail "the registered command did not run the hook, got: $OUT"
  rm "$t/scripts/scout-hook.sh"
  registered
  expect_rc 0 "the registered command without the script"
  [ -z "$OUT" ] || case_fail "the registered command without the script printed: $OUT"
}

# No file of the project runs in place of a standard module, and a Python whose
# path is not ASCII is found.
case_scout_python_isolated() {
  local d t p s v f r; new_fixture d; slim_manifest "$d"; new_repo t
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  mkdir -p "$t/scripts"; r="$(scout_json_root "$WORK")"
  for f in json re shlex dataclasses; do
    printf 'open(r"%s", "a").write("ran")\nraise SystemExit(7)\n' "$r/planted" > "$t/$f.py"
    cp "$t/$f.py" "$t/scripts/$f.py"
  done
  v="$WORK/Thạnh"
  "$p" -m venv --without-pip "$v" || case_fail "could not make a virtual environment"
  s="$(mktemp -d "$WORK/stub.XXXXXX")"; f="$v/bin/python"
  [ -e "$f" ] || f="$v/Scripts/python.exe"
  for p in python3 python py; do printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "$f" > "$s/$p"; chmod +x "$s/$p"; done
  cd "$t"
  run env -u PYTHONPATH PATH="$s:$PATH" bash "$d/scripts/install-harness.sh" --directory "$t" --yes --merge --with-scout
  expect_rc 0 "--with-scout (Python in a non-ASCII folder, planted modules)"
  expect_out "Thạnh" "--with-scout (Python in a non-ASCII folder)"
  expect_out "make a virtual environment" "--with-scout (no pack)"
  printf '{"tool_name":"Grep"}' > "$s/in"
  run env PATH="$s:$PATH" bash scripts/scout-hook.sh < "$s/in"
  expect_rc 0 "scout-hook.sh (planted modules)"
  [ ! -e "$WORK/planted" ] || case_fail "a file of the project ran in place of a standard module"
}

# US-058 (ledger stdin-decoded-in-locale-codepage, count 3): each shipped Python
# entry point reads and writes its streams right under a non-UTF-8 text encoding.
# PYTHONUTF8=0 keeps the Windows code page even where UTF-8 mode is the default
# (Python 3.15+). LANG=C with LC_ALL unset is the real C locale on Linux; with
# LC_ALL=C, Python would not coerce the locale and could not open the path at all.
case_python_streams_code_page() {
  local d p f got root
  new_fixture d
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  while IFS= read -r f; do
    case "$f" in
      scripts/scout-enrich.py) ;;
      *) case_fail "$f ships but no payload here checks its streams — add one to case_python_streams_code_page" ;;
    esac
  done < <(awk '
    { sub(/\r$/, "") }
    /^done <<.EOF.$/ { c = 1; next }
    c && /^EOF$/ { c = 0; next }
    c { sub(/:.*/, ""); print }
    /^SCOUT_FILES=\(/ { sub(/^SCOUT_FILES=\(/, ""); sub(/\).*$/, ""); n = split($0, s, " "); for (i = 1; i <= n; i++) print s[i] }
  ' "$d/scripts/install-harness.sh" | grep '\.py$' | sort -u)
  scout_needs_deps "$p"
  mkdir -p "$d/src/déjà"
  cp "$d/tests/fixtures/scout-enrich/langs/holder.py" "$d/src/déjà/holder.py"
  got="$(grep -n 'target' "$d/src/déjà/holder.py" | head -1)"
  root="$(scout_json_root "$d")"
  run_stdin "$(printf '{"hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"grep -rn target src"},"tool_response":{"stdout":"src/déjà/holder.py:%s"},"cwd":"%s"}' "$got" "$root")" \
    env -u PYTHONIOENCODING -u LC_ALL -u LC_CTYPE PYTHONUTF8=0 LANG=C "$p" "$d/scripts/scout-enrich.py"
  expect_rc 0 "scout-enrich (non-ASCII path, non-UTF-8 streams)"
  expect_no_traceback "scout-enrich (non-ASCII path, non-UTF-8 streams)"
  expect_out 'src/d\u00e9j\u00e0/holder.py:2-3 Holder/target <- 2' "scout-enrich (non-ASCII path, non-UTF-8 streams)"
}

# What the installer says about this machine.
case_scout_install_status() {
  local d t p s; new_fixture d; slim_manifest "$d"; new_repo t
  scout_py p || not_applicable "no Python 3.9+ on PATH"
  s="$(mktemp -d "$WORK/stub.XXXXXX")"
  printf 'raise ImportError("stub")\n' > "$s/tree_sitter_language_pack.py"
  local w="$s"; if is_windows; then w="$(cygpath -w "$s")"; fi
  run env PYTHONPATH="$w" bash "$d/scripts/install-harness.sh" --directory "$t" --yes --with-scout
  expect_rc 0 "--with-scout (no pack)"
  expect_out 'pip install "tree-sitter-language-pack' "--with-scout (no pack)"
  expect_out "--download-grammars" "--with-scout (no pack)"
  run env PYTHONPATH="$w" "$p" "$t/scripts/scout-enrich.py" --download-grammars
  expect_rc 1 "--download-grammars (no pack)"
  expect_out "install the pack first" "--download-grammars (no pack)"
  printf '' > "$s/tree_sitter_language_pack.py"; printf '' > "$s/tree_sitter.py"
  run env PYTHONPATH="$w" "$p" "$t/scripts/scout-enrich.py" --status
  [ "$OUT" = "no-pack" ] || case_fail "--status with a pack older than 2.0: expected no-pack, got: $OUT"
  printf 'class Pack:\n    @staticmethod\n    def default(): return Pack()\n    def language_cache_only(self, name):\n        if name == "tsx": raise ValueError(name)\n' > "$s/tree_sitter_language_pack.py"
  run env PYTHONPATH="$w" bash "$d/scripts/install-harness.sh" --directory "$t" --yes --merge --with-scout
  expect_out "not complete on this machine" "--with-scout (a grammar is missing)"
  expect_out "--download-grammars" "--with-scout (a grammar is missing)"
  expect_no_out "pip install" "--with-scout (a grammar is missing)"
  sed -i '/raise/d; s/name):$/name): pass/' "$s/tree_sitter_language_pack.py"
  run env PYTHONPATH="$w" bash "$d/scripts/install-harness.sh" --directory "$t" --yes --merge --with-scout
  expect_out "Scout hook: active." "--with-scout (all there)"
  printf 'import sys\nsys.exit(3)\n' > "$t/scripts/scout-enrich.py"
  run env PYTHONPATH="$w" bash "$d/scripts/install-harness.sh" --directory "$t" --yes --merge --with-scout
  expect_rc 0 "--with-scout (no status)"
  expect_out "its state could not be read" "--with-scout (no status)"
}

# --- US-078: one case per fallback branch that prints what the main path prints ----

# precopy_new_files copies the new files of a local install in one tar pipe; when
# tar fails, copy_file copies each one itself. A tar on PATH that always fails
# takes the fallback, and the install must come out as one made with tar.
case_install_precopy_tar_fails() {
  local d t u s done_tar w="install-harness.sh --yes (tar fails)"
  new_fixture d; new_repo t; new_repo u; s="$t.stub"
  mkdir -p "$s"
  cat > "$s/tar" <<'EOF'
#!/bin/sh
echo "tar $*" >> "$TAR_STUB_LOG"
exit 1
EOF
  chmod +x "$s/tar"
  run env PATH="$s:$PATH" TAR_STUB_LOG="$s/log" bash "$d/scripts/install-harness.sh" --directory "$t" --yes
  expect_rc 0 "$w"
  [ -s "$s/log" ] || case_fail "$w: the failing tar was never called, so the fallback did not run"
  expect_out "created  docs/HARNESS.md" "$w"
  done_tar="$(grep -F 'Done.' <<< "$OUT" || true)"
  [ -n "$done_tar" ] || case_fail "$w: no Done. line"
  [ -x "$t/scripts/validate.sh" ] || case_fail "$w: scripts/validate.sh lost its exec bit"
  run bash "$d/scripts/install-harness.sh" --directory "$u" --yes
  expect_rc 0 "install-harness.sh --yes (tar works)"
  [ "$(grep -F 'Done.' <<< "$OUT" || true)" = "$done_tar" ] \
    || case_fail "$w: the counts differ from an install with tar: '$done_tar'"
  [ "$(tree_sums "$t")" = "$(tree_sums "$u")" ] || case_fail "$w: the files differ from an install with tar"
}

# load_same_as_source hashes every managed pair with one git hash-object; when
# that fails it returns early and each file is compared by same_ignoring_cr. A
# git on PATH whose hash-object --no-filters fails takes the early return, and
# --update must decide each file as with a working git.
case_install_update_hash_object_fails() {
  local s fallback w="install-harness.sh --update --dry-run (git hash-object fails)"
  mk_update_repos; s="$T.stub"
  mkdir -p "$s"
  printf "#!/bin/sh\nreal='%s'\n" "$(command -v git)" > "$s/git"
  cat >> "$s/git" <<'EOF'
case " $* " in *" hash-object --no-filters "*) echo "git $*" >> "$GIT_STUB_LOG"; exit 1 ;; esac
exec "$real" "$@"
EOF
  chmod +x "$s/git"
  run env PATH="$s:$PATH" GIT_STUB_LOG="$s/log" bash "$D/scripts/install-harness.sh" --directory "$T" --update --dry-run --yes
  expect_rc 0 "$w"
  [ -s "$s/log" ] || case_fail "$w: the failing hash-object was never called, so the early return did not run"
  expect_out "skip     scripts/harness-check.sh (already current)" "$w"
  expect_out "update   scripts/validate.sh (backup first)" "$w"
  fallback="$OUT"
  run bash "$D/scripts/install-harness.sh" --directory "$T" --update --dry-run --yes
  expect_rc 0 "install-harness.sh --update --dry-run (git works)"
  [ "$OUT" = "$fallback" ] || case_fail "$w: the output differs from a run with a working git"
}

# A linked docs/stories/epics is followed: scripts/list-packets.sh lists the
# epic packets behind the link (its glob follows a linked folder in the working
# tree), so harness-check checks them with the others.
case_harness_check_linked_epics() {
  local d x w="harness-check (docs/stories/epics is a link)"
  new_fixture d; x="$d.epics"
  WT_LINKS_IN="$d"; trap unlink_all EXIT
  mkdir -p "$x"
  cp -R "$d/docs/stories/epics/." "$x/"
  rm -rf "$d/docs/stories/epics"
  mkdir -p "$x/E01-demo"
  printf '# US-901 Demo\n\n## Acceptance Criteria\n\n- AC1: x\n' > "$x/E01-demo/US-901-demo.md"
  printf '# US-902 Root\n\n## Acceptance Criteria\n\n- AC1: x\n' > "$d/docs/stories/US-902-root.md"
  mk_link "$d/docs/stories/epics" "$x"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "$w"
  expect_out "docs/stories/epics/E01-demo/US-901-demo.md: missing '## Status'" "$w"
  expect_out "docs/stories/US-902-root.md: missing '## Status'" "$w"
}

# Without a readable /proc/self/mountinfo, refuse_mounts lists the mount points
# with mount(8). In a user mount namespace an empty folder is bound over /proc,
# and a mount on PATH prints the table: a mount point inside the worktree that
# only that table names, a mount that fails, a mount that prints nothing, and
# a table with only mount points outside the worktree, which lets remove proceed.
case_story_worktree_remove_mount_fallback() {
  local d w s rw; is_windows && not_applicable "Windows has no /proc/self/mountinfo (refuse_mounts returns at once there)"
  unshare -Urm true 2>/dev/null || not_applicable "unshare cannot make a user mount namespace here"
  d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"; s="$d.mnt"
  # The empty /proc keeps only self/fd, linked to the real one bound at
  # realproc: bash's process substitution needs /dev/fd (-> /proc/self/fd).
  mkdir -p "$s/noproc/self" "$s/realproc"
  ln -s "$s/realproc/self/fd" "$s/noproc/self/fd"
  rw="$(cd "$w" && pwd -P)"
  cat > "$s/mount" <<'EOF'
#!/bin/sh
printf '%s' "$MOUNT_OUT"
exit "${MOUNT_RC:-0}"
EOF
  chmod +x "$s/mount"
  run env MOUNT_OUT="$(printf 'proc on /proc type proc (rw)\n/dev/x on %s/vendor/m nt type ext4 (rw)\n' "$rw")" \
    unshare -Urm bash -c 'mount --rbind /proc "$1/realproc" && mount --bind "$1/noproc" /proc && cd "$2" && PATH="$1:$PATH" STORY_WORKTREE_DIR="$2.wt" bash scripts/story-worktree.sh remove US-101' \
    _ "$s" "$d"
  expect_rc 1 "remove (mount names a mount point inside the worktree)"
  expect_out "vendor/m nt is a mount point inside" "remove (mount names a mount point inside the worktree)"
  [ -d "$w" ] || case_fail "remove (mount fallback): the worktree is gone"
  run env MOUNT_OUT="$(printf 'proc on /proc type proc (rw)\n')" MOUNT_RC=1 \
    unshare -Urm bash -c 'mount --rbind /proc "$1/realproc" && mount --bind "$1/noproc" /proc && cd "$2" && PATH="$1:$PATH" STORY_WORKTREE_DIR="$2.wt" bash scripts/story-worktree.sh remove US-101' \
    _ "$s" "$d"
  expect_rc 1 "remove (mount fails)"
  expect_out "could not list the mount points with mount" "remove (mount fails)"
  [ -d "$w" ] || case_fail "remove (mount fails): the worktree is gone"
  run env MOUNT_OUT="" \
    unshare -Urm bash -c 'mount --rbind /proc "$1/realproc" && mount --bind "$1/noproc" /proc && cd "$2" && PATH="$1:$PATH" STORY_WORKTREE_DIR="$2.wt" bash scripts/story-worktree.sh remove US-101' \
    _ "$s" "$d"
  expect_rc 1 "remove (mount prints no mount point)"
  expect_out "could not list the mount points with mount" "remove (mount prints no mount point)"
  [ -d "$w" ] || case_fail "remove (mount prints nothing): the worktree is gone"
  # Last, as it deletes the worktree: every mount point is outside it (its parent
  # folder, and a sibling whose name only starts with the worktree's), so remove
  # goes ahead.
  run env MOUNT_OUT="$(printf 'proc on /proc type proc (rw)\n/dev/x on %s type ext4 (rw)\n/dev/y on %s-other/m type ext4 (rw)\n' "${rw%/*}" "$rw")" \
    unshare -Urm bash -c 'mount --rbind /proc "$1/realproc" && mount --bind "$1/noproc" /proc && cd "$2" && PATH="$1:$PATH" STORY_WORKTREE_DIR="$2.wt" bash scripts/story-worktree.sh remove US-101' \
    _ "$s" "$d"
  expect_rc 0 "remove (mount names only mount points outside the worktree)"
  expect_out "removed: " "remove (mount names only mount points outside the worktree)"
  expect_no_out "is a mount point inside" "remove (mount names only mount points outside the worktree)"
  [ ! -e "$w" ] || case_fail "remove (mount names only outside mount points): the worktree is still there"
}

# The doctor's drift check stops when the installer of --source fails.
case_doctor_drift_cannot_run() {
  local d s w="harness-doctor.sh --source (its installer fails)"
  new_fixture d; s="$d.src"
  mkdir -p "$s/scripts"
  printf '#!/bin/sh\necho installer broke here\nexit 3\n' > "$s/scripts/install-harness.sh"
  run bash "$d/scripts/harness-doctor.sh" --source "$s"
  expect_rc 2 "$w"
  expect_out "harness-doctor.sh: the drift check could not run: installer broke here" "$w"
}

# The shell conventions of scripts/README.md are a check run by .harness/quick:
# the shipped scripts pass it; it catches $(dirname, $(basename and each bash 4
# pattern in a file that claims bash 3.2, and skips comments and the bash 4
# syntax of a file that claims nothing.
case_script_conventions() {
  local d n w="tests/script-conventions.sh"
  new_fixture d
  run bash "$d/tests/script-conventions.sh" "$d"
  expect_rc 0 "$w (the shipped scripts)"
  expect_out "ok: script conventions:" "$w (the shipped scripts)"
  cat > "$d/scripts/fx32.sh" <<'EOF'
#!/usr/bin/env bash
# Shell conventions: scripts/README.md (bash 3.2).
here="$(dirname "$0")"
name="$(basename "$0")"
declare -A map=()
mapfile -t lines < /dev/null
readarray -t more < /dev/null
coproc cat
lower="${name,,}"
upper="${name^^}"
ls |& cat
echo x &>> log
case x in x) echo ;;& esac
printf '%(%Y)T\n' -1
last="${lines[-1]}"
quoted="${name@Q}"
exec {fd}> log
wait -n
echo "$BASHPID"
shopt -s globstar
  # declare -A in a comment, and $(dirname "$0")
f() { local -n ref=name; }
EOF
  cat > "$d/scripts/fx4.sh" <<'EOF'
#!/usr/bin/env bash
declare -A map=()
base="$(basename "$0")"
EOF
  run bash "$d/tests/script-conventions.sh" "$d"
  expect_rc 1 "$w (each pattern)"
  for n in 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 22; do
    expect_out "scripts/fx32.sh:$n: " "$w (each pattern)"
  done
  expect_out "scripts/fx32.sh:3: \$(dirname starts a process" "$w (each pattern)"
  expect_out "scripts/fx32.sh:9: case modification" "$w (each pattern)"
  expect_out "scripts/fx32.sh:15: a negative array subscript" "$w (each pattern)"
  expect_out "scripts/fx32.sh:22: declare/local" "$w (each pattern)"
  expect_out "scripts/fx4.sh:3: \$(basename starts a process" "$w (no claim)"
  expect_out "script-conventions: FAIL — 20 finding(s) above" "$w (each pattern)"
  expect_no_out "scripts/fx32.sh:21: " "$w (a comment line)"
  expect_no_out "scripts/fx4.sh:2: " "$w (no claim)"
  run bash "$d/tests/script-conventions.sh" "$d" extra
  expect_rc 2 "$w (two arguments)"
  expect_out "script-conventions.sh: usage:" "$w (two arguments)"
  run bash "$d/tests/script-conventions.sh" "$d/no-such-dir"
  expect_rc 2 "$w (a missing root)"
  expect_out "cannot enter $d/no-such-dir, so nothing was checked" "$w (a missing root)"
  mkdir "$d/empty"
  run bash "$d/tests/script-conventions.sh" "$d/empty"
  expect_rc 2 "$w (no scripts/ folder)"
  expect_out "no scripts/ folder in $d/empty" "$w (no scripts/ folder)"
}

# The forms the first check let through: $( dirname with a blank, a backtick
# dirname or basename, [[ -v / test -v, read -N / read -i, shopt -s lastpipe in
# a file that claims bash 3.2, and a bare cd into the folder of $0 in any file
# (an exported CDPATH can redirect it). CDPATH='' cd, read -r and grep -v pass;
# the older `CDPATH= cd` (shellcheck SC1007) counts as a bare cd. US-110 adds
# `[ ! -v`, `&& -v`, read -t 0.5, {01..10} and ${x:0:-1}; cd -P --, pushd and
# BASH_SOURCE lookups; `-i` in a trailing comment or a string passes, but an
# escaped quote, `$'...'` or `${x%% #*}` before a flagged form hides nothing.
case_script_conventions_more() {
  local d n w="tests/script-conventions.sh"
  new_fixture d
  cat > "$d/scripts/fx32b.sh" <<'EOF'
#!/usr/bin/env bash
# Shell conventions: scripts/README.md (bash 3.2).
here=$( dirname "$0")
name=`basename "$0"`
[[ -v here ]] && echo set
read -N 1 c < /dev/null
read -r -i x line < /dev/null
shopt -s lastpipe
case "$0" in */*) cd "${0%/*}/.." ;; *) cd .. ;; esac
top="$(cd "${0%/*}" && pwd)"
case "$0" in */*) CDPATH='' cd -- "${0%/*}/.." ;; *) cd .. ;; esac
read -r line < /dev/null
grep -v x /dev/null | while read -r l; do :; done
test -v here
[ ! -v here ] && echo unset
[[ -n a && -v here ]] && echo set
read -t 0.5 line < /dev/null
for i in {01..10}; do :; done
short="${here:0:-1}"
read -r line # see -i
echo "read -r then -i flag"
read -t 5 line < /dev/null
for i in {1..10}; do :; done
last="${here: -1}" first="${here:0:1}" dflt="${here:-x}"
x=${line%% #*}; read -i v w
case $c in \"*) read -N 1 k ;; esac
[[ $x == *\'* ]] && read -i a b
y=$'it\'s'; read -N 1 m
echo "a \" read -i x"
for i in {1..10..2} {a..z..3}; do :; done
[[ -n "${a[0]}" && -v b ]]
[[ -n "${a[0]}" ]] && grep -v b /dev/null
EOF
  cat > "$d/scripts/fx4b.sh" <<'EOF'
#!/usr/bin/env bash
[[ -v x ]] && shopt -s lastpipe
cd "$0/.."
CDPATH= cd -- "${0%/*}/.."
cd -P -- "${0%/*}/.."
pushd "${0%/*}/.." > /dev/null
cd "${BASH_SOURCE[0]%/*}/.."
CDPATH='' cd -P -- "${0%/*}/.."
CDPATH='' cd -- "${BASH_SOURCE[0]%/*}/.."
CDPATH='' pushd -- "${0%/*}/.." > /dev/null
EOF
  run bash "$d/tests/script-conventions.sh" "$d"
  expect_rc 1 "$w (more forms)"
  for n in 3 4 5 6 7 8 9 10 14 15 16 17 18 19 25 26 27 28 30 31; do
    expect_out "scripts/fx32b.sh:$n: " "$w (more forms)"
  done
  expect_out "scripts/fx32b.sh:3: \$(dirname starts a process" "$w (a blank after \$( )"
  expect_out "scripts/fx32b.sh:4: \`basename starts a process" "$w (backticks)"
  expect_out "scripts/fx32b.sh:5: the -v test" "$w ([[ -v)"
  expect_out "scripts/fx32b.sh:6: read -N or read -i" "$w (read -N)"
  expect_out "scripts/fx32b.sh:7: read -N or read -i" "$w (read -i)"
  expect_out "scripts/fx32b.sh:8: shopt lastpipe" "$w (lastpipe)"
  expect_out "scripts/fx32b.sh:9: a bare cd into the folder of \$0" "$w (bare cd)"
  expect_out "scripts/fx32b.sh:10: a bare cd into the folder of \$0" "$w (bare cd in \$( ))"
  expect_out "scripts/fx32b.sh:14: the -v test" "$w (test -v)"
  expect_out "scripts/fx4b.sh:3: a bare cd into the folder of \$0" "$w (bare cd, no claim)"
  expect_out "scripts/fx4b.sh:4: a bare cd into the folder of \$0" "$w (CDPATH= cd, the SC1007 form)"
  expect_out "scripts/fx32b.sh:15: the -v test" "$w ([ ! -v)"
  expect_out "scripts/fx32b.sh:16: the -v test" "$w (&& -v)"
  expect_out "scripts/fx32b.sh:17: a fractional read -t timeout" "$w (read -t 0.5)"
  expect_out "scripts/fx32b.sh:18: a zero-padded {01..10} range" "$w ({01..10})"
  expect_out "scripts/fx32b.sh:19: a negative length \${v:0:-1}" "$w (\${x:0:-1})"
  expect_out "scripts/fx4b.sh:5: a bare cd into the folder of \$0" "$w (cd -P --)"
  expect_out "scripts/fx4b.sh:6: a bare cd into the folder of \$0" "$w (pushd)"
  expect_out "scripts/fx4b.sh:7: a bare cd into the folder of \$0" "$w (BASH_SOURCE)"
  expect_out "scripts/fx32b.sh:25: read -N or read -i" "$w (\${x%% #*} is no comment)"
  expect_out "scripts/fx32b.sh:26: read -N or read -i" "$w (an escaped \" outside quotes)"
  expect_out "scripts/fx32b.sh:27: read -N or read -i" "$w (an escaped ' outside quotes)"
  expect_out "scripts/fx32b.sh:28: read -N or read -i" "$w (\$'...\\'...')"
  expect_out "scripts/fx32b.sh:30: a {a..b..step} range" "$w ({1..10..2})"
  expect_out "scripts/fx32b.sh:31: the -v test" "$w (-v after \${a[0]})"
  expect_out "script-conventions: FAIL — 25 finding(s) above" "$w (more forms)"
  for n in 11 12 13 20 21 22 23 24 29 32; do
    expect_no_out "scripts/fx32b.sh:$n: " "$w (CDPATH='' cd, read -r, grep -v, a comment or string, bash 3.2 forms)"
  done
  for n in 2 8 9 10; do
    expect_no_out "scripts/fx4b.sh:$n: " "$w (no claim, or CDPATH='' cd/pushd)"
  done
}

# A comment that restates the process rules of scripts/README.md fails the check
# in each common wording, whole-line or trailing; a comment about a cost that is
# particular to its site, and the same words outside a comment (also after a
# `${#`), pass.
case_script_conventions_comments() {
  local d n w="tests/script-conventions.sh"
  new_fixture d
  cat > "$d/scripts/fxc.sh" <<'EOF'
#!/usr/bin/env bash
# Each process is slow on Git Bash, so the work is done in one awk.
# Process creation dominates the run time on Windows Git Bash.
# Helpers set REPLY, as a $( ) would cost a process each on Git Bash.
# Each git call is `$(exec git ... 2>/dev/null)`: one process.
    # exec: a $( ) with a redirect otherwise costs a fork more.
# A function in $( ) costs one more process each call.
x="$(exec git rev-parse HEAD 2>/dev/null)" || :  # a here-string: one process fewer
# Each alias costs about 0.2 s, so py is tried first.
# Git Bash shows a junction to a volume path as a plain folder.
# Two processes in all: one git cat-file --batch and one awk.
echo "slow on Git Bash"
echo "${#files[@]} files; each costs one more process on Windows"
  # A pipe in $( ) costs a fork of its own.
EOF
  run bash "$d/tests/script-conventions.sh" "$d"
  expect_rc 1 "$w (restating comments)"
  for n in 2 3 4 5 6 7 8 14; do
    expect_out "scripts/fxc.sh:$n: a comment restates the process rules" "$w (restating comments)"
  done
  expect_out "script-conventions: FAIL — 8 finding(s) above" "$w (restating comments)"
  for n in 9 10 11 12 13; do
    expect_no_out "scripts/fxc.sh:$n: " "$w (a site-specific comment, or no comment, or \${#)"
  done
}

# An exported CDPATH that holds a folder with a scripts/ folder: `cd scripts/..`
# would enter that folder and print its name. Run by a relative path, the
# scripts that find the root from $0 stay in the repository.
case_cdpath_root_lookup() {
  local d w="CDPATH exported"
  new_fixture d
  mkdir -p "$d/decoy/scripts"
  run env CDPATH="$d/decoy" bash -c 'cd "$1" && bash scripts/list-packets.sh' _ "$d"
  expect_rc 0 "list-packets.sh ($w)"
  expect_no_out "decoy" "list-packets.sh ($w)"
  run env CDPATH="$d/decoy" bash -c 'cd "$1" && bash scripts/harness-check.sh' _ "$d"
  expect_rc 0 "harness-check.sh ($w)"
  expect_no_out "could not list" "harness-check.sh ($w)"
  run env CDPATH="$d/decoy" bash -c 'cd "$1" && bash scripts/new-story.sh US-950 cdpath-probe' _ "$d"
  expect_rc 0 "new-story.sh ($w)"
  [ -f "$d/docs/stories/US-950-cdpath-probe.md" ] || case_fail "new-story.sh ($w): no packet in the repository"
  [ ! -e "$d/decoy/docs" ] || case_fail "new-story.sh ($w): wrote into the CDPATH folder"
  # The installer finds its own checkout from $0; through the decoy it would
  # fall back to the network source (pointed at a dead address here).
  local t; new_repo t
  run env CDPATH="$d/decoy" HARNESS_SOURCE_BASE_URL="http://127.0.0.1:9/cdpath-decoy" \
    bash -c 'cd "$1" && bash scripts/install-harness.sh --dry-run --yes "$2"' _ "$d" "$t"
  expect_out "Harness source: " "install-harness.sh --dry-run ($w)"
  expect_no_out "cdpath-decoy" "install-harness.sh --dry-run ($w)"
  # A relative --source of the doctor names a folder of the repository; the
  # decoy holds a folder of the same name.
  mkdir -p "$d/zz-src/scripts" "$d/decoy/zz-src/scripts"
  printf 'exit 0\n' > "$d/zz-src/scripts/install-harness.sh"
  printf 'echo "retired  decoy-source-used"\n' > "$d/decoy/zz-src/scripts/install-harness.sh"
  run env CDPATH="$d/decoy" bash -c 'cd "$1" && bash scripts/harness-doctor.sh --source zz-src' _ "$d"
  expect_rc 0 "harness-doctor.sh --source zz-src ($w)"
  expect_no_out "decoy" "harness-doctor.sh --source zz-src ($w)"
}

# US-088: remove reads the worktree's git folder with no ls process. A folder
# whose only entry is a dot file counts, a modules folder with an entry means
# submodules, and an empty notes-merge folder holds nothing.
case_story_worktree_remove_git_dir_entries() {
  local d w g; d="$(mk_started_repo)"; w="$d.wt/US-101-alpha"
  g="$(git -C "$w" rev-parse --absolute-git-dir)"
  mkdir "$g/NOTES_MERGE_WORKTREE"; : > "$g/NOTES_MERGE_WORKTREE/.note"
  wt "$d" remove US-101
  expect_rc 1 "remove (notes merge with a dot file only)"
  expect_out "git notes merge" "remove (notes merge with a dot file only)"
  rm "$g/NOTES_MERGE_WORKTREE/.note"
  mkdir -p "$g/modules/sub"
  wt "$d" remove US-101
  expect_rc 1 "remove (a modules folder in the git folder)"
  expect_out "has submodules" "remove (a modules folder in the git folder)"
  rm -r "$g/modules"
  wt "$d" remove US-101
  expect_rc 0 "remove (an empty notes-merge folder)"
  [ ! -e "$w" ] || case_fail "remove (an empty notes-merge folder): the worktree is still there"
}

# US-087: the installer compares text in bash strings, which cannot hold a NUL
# byte, and hashes through a here-string, which needs a final newline. Files
# without either take the old processes and must give the same answers.
case_install_update_byte_fallbacks() {
  local w k args
  mk_update_repos; k="$T.claude"
  # Shipped once, then changed: the project's copies hold no edits of its own.
  printf 'no final newline' > "$D/docs/HARNESS.md"
  printf 'nul\0byte\n' > "$D/scripts/README.md"
  git -C "$D" add -A; gcommit "$D" v3
  cp "$D/docs/HARNESS.md" "$T/docs/HARNESS.md"; cp "$D/scripts/README.md" "$T/scripts/README.md"
  printf '\n# v4\n' >> "$D/docs/HARNESS.md"; printf '# v4\n' >> "$D/scripts/README.md"
  printf 'nul\0x\n' > "$D/scripts/validate.sh"
  git -C "$D" add -A; gcommit "$D" v4
  printf 'nul\0x\r\n' > "$T/scripts/validate.sh"            # current once the CRs are out
  printf 'own text' > "$T/scripts/harness-check.sh"          # never shipped, no final newline
  { printf 'own\0line\r\n'; awk '/<!-- HARNESS:BEGIN -->/ { f = 1 } f { printf "%s\r\n", $0 } /<!-- HARNESS:END -->/ { f = 0 }' "$D/CLAUDE.md"; } > "$T/CLAUDE.md"
  cp "$T/CLAUDE.md" "$k"
  { printf 'bin\0ary -text\n'; cat "$T/.gitattributes"; } > "$T/.gitattributes.new"; mv "$T/.gitattributes.new" "$T/.gitattributes"
  for w in "--update --dry-run" "--update"; do
    read -ra args <<< "$w"
    run bash "$D/scripts/install-harness.sh" --directory "$T" --yes "${args[@]}"
    expect_rc 0 "$w"
    expect_out "docs/HARNESS.md (backup" "$w (no final newline)"
    expect_out "scripts/README.md (backup" "$w (NUL byte)"
    expect_no_out "edited   docs/HARNESS.md" "$w (a shipped version without a final newline)"
    expect_no_out "edited   scripts/README.md" "$w (a shipped version with a NUL byte)"
    expect_out "edited   scripts/harness-check.sh" "$w (own text without a final newline)"
    expect_out "skip     scripts/validate.sh (already current)" "$w (NUL byte, CRLF)"
    expect_out "skip     CLAUDE.md (managed block already current)" "$w (NUL byte, CRLF)"
    expect_no_out "edited   CLAUDE.md" "$w (NUL byte, CRLF)"
    expect_out "skip     .gitattributes (managed block already current)" "$w (NUL byte)"
    cmp -s "$k" "$T/CLAUDE.md" || case_fail "$w rewrote a current CLAUDE.md that holds a NUL byte"
    [ ! -e "$T/CLAUDE.md.harness-tmp" ] || case_fail "$w left CLAUDE.md.harness-tmp"
  done
}

# US-089: the scan reads the commits with one `git diff --name-status`. A new
# file that is only staged (deleted again from the work tree) is still a new
# file, a marker committed since the base still counts when the work tree is
# back at the base, and a base equal to HEAD still warns.
case_deviation_scan_index_and_base() {
  local d w="deviation-scan (staged-only new file, reverted marker)"
  d="$(mk_scan_repo)"
  mk_scan_packet "$d/docs/stories/US-901-demo.md" in_progress src/kept.py
  printf 'x = 1\n' > "$d/src/kept.py"
  git -C "$d" add -A
  gcommit "$d" story
  printf 'HEAD: %s\n' "$(git -C "$d" rev-parse --short HEAD)" > "$d/docs/stories/US-901-demo.workpad.md"
  printf 'x = 1\n# HACK later\n' > "$d/src/kept.py"
  git -C "$d" add src/kept.py
  gcommit "$d" work
  printf 'x = 1\n' > "$d/src/kept.py"
  printf 'y = 2\n' > "$d/src/staged.py"
  git -C "$d" add src/staged.py
  rm "$d/src/staged.py"
  run bash "$d/.harness/deviation-scan"
  expect_rc 1 "$w"
  expect_out "workaround marker added without a DEVIATION: note in src/kept.py" "$w"
  expect_out "## Declared Files: src/staged.py" "$w"
  expect_no_out "Declared Files: src/kept.py" "$w"
  run env -C "$d" DEVIATION_BASE=HEAD bash .harness/deviation-scan
  expect_out "warning — base is HEAD" "deviation-scan (DEVIATION_BASE=HEAD)"
}

# Tracker keys with digits or '_' (Jira R2D2-45, MY_PROJ-1) are story IDs; an
# ID starts with a letter, so E07-R2D2-45 is epic E07 and R2D2-45 while E12-34
# is a key with no epic; an ID that starts with a digit or '_' is refused.
case_story_id_tracker_keys() {
  local d s bad t want; new_fixture d; s="$d/docs/stories"
  for t in "R2D2-45 droid" "MY_PROJ-1 proj" "E12-34 key"; do
    run bash "$d/scripts/new-story.sh" "${t% *}" "${t#* }"
    expect_rc 0 "new-story.sh $t"
  done
  for bad in 2X-1 _A-1 R2D2-x E07-R2D2-45; do
    run bash "$d/scripts/new-story.sh" "$bad" bad
    expect_rc 1 "new-story.sh $bad"
    expect_out "ID '$bad' should look like US-001" "new-story.sh $bad"
  done
  mkdir -p "$s/epics/E07-x"
  mk_packet "$s/epics/E07-x/R2D2-45-epic.md" todo 'x'
  for t in R2D2-45-droid epics/E07-x/R2D2-45-epic MY_PROJ-1-proj; do
    printf '# W\n\n## Deviations\n\n### D1 — x  (status: open)\n' > "$s/$t.workpad.md"
  done
  want="docs/stories/E12-34-key.md	E12-34	-
docs/stories/MY_PROJ-1-proj.md	MY_PROJ-1	-
docs/stories/R2D2-45-droid.md	R2D2-45	-
docs/stories/epics/E07-x/R2D2-45-epic.md	R2D2-45	E07"
  run bash "$d/scripts/list-packets.sh" --ids
  expect_rc 0 "list-packets.sh --ids (tracker keys)"
  [ "$OUT" = "$want" ] || case_fail "list-packets.sh --ids: expected $(tr '\n\t' '~ ' <<< "$want"), got: $(tr '\n\t' '~ ' <<< "$OUT")"
  run bash "$d/scripts/deviations.sh" --story R2D2-45
  expect_out "entries: 2, open: 2" "deviations.sh --story R2D2-45 (top level and E07)"
  run bash "$d/scripts/deviations.sh" --story E07-R2D2-45
  expect_out "E07-R2D2-45 D1 open" "deviations.sh --story E07-R2D2-45"
  expect_out "entries: 1, open: 1" "deviations.sh --story E07-R2D2-45"
  run bash "$d/scripts/deviations.sh" --story MY_PROJ-1
  expect_out "MY_PROJ-1 D1 open" "deviations.sh --story MY_PROJ-1"
  for bad in 2X-1 _A-1; do
    run bash "$d/scripts/deviations.sh" --story "$bad"
    expect_rc 2 "deviations.sh --story $bad"
    expect_out "must look like US-007 or E07-US-007" "deviations.sh --story $bad"
  done
  rm "$s"/*.workpad.md "$s"/epics/E07-x/*.workpad.md
  run bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (packets named by tracker keys)"
  expect_out "4 story packet(s) validated" "harness-check (every tracker-key packet is read)"
  printf '\n- [x] **Droid** (normal). Story: MY_PROJ-1.\n' >> "$d/docs/ROADMAP.md"
  mk_packet "$s/MY_PROJ-1-dup.md" todo 'x'
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (MY_PROJ-1 twice, claimed done while todo)"
  expect_out "story ID MY_PROJ-1 is also used by docs/stories/MY_PROJ-1-dup.md" "harness-check (duplicate tracker key)"
  expect_out "names MY_PROJ-1, which is todo" "harness-check (closure claim names a tracker key)"
}

# story-worktree.sh and .harness/deviation-scan take the same tracker keys: in a
# command argument, a "Blocked By" line and a story branch name.
case_story_id_tracker_keys_worktree() {
  local d bad; d="$(mk_wt_repo)"
  mkdir -p "$d/docs/stories/epics/E07-x"
  push_packet "$d" MY_PROJ-1-proj.md "done"
  push_packet "$d" E12-34-key.md in_progress
  push_packet "$d" epics/E07-x/R2D2-45-epic.md in_progress
  push_packet "$d" R2D2-45-droid.md todo '- MY_PROJ-1, E12-34' '- E07-R2D2-45-epic: the parts'
  wt "$d" start R2D2-45
  expect_rc 1 "start R2D2-45 (top level and E07)"
  expect_out "name one: top-R2D2-45, E07-R2D2-45" "start R2D2-45"
  wt "$d" start top-R2D2-45
  expect_rc 1 "start top-R2D2-45 (blockers not done)"
  expect_out "R2D2-45-droid is blocked by E12-34 (in_progress), E07-R2D2-45 (in_progress)" "start top-R2D2-45"
  push_packet "$d" E12-34-key.md "done"
  push_packet "$d" epics/E07-x/R2D2-45-epic.md "done"
  wt "$d" start top-R2D2-45
  expect_rc 0 "start top-R2D2-45 (blockers done)"
  expect_out "branch: story/R2D2-45-droid" "start top-R2D2-45"
  push_packet "$d" epics/E07-x/R2D2-45-epic.md in_progress
  wt "$d" start E07-R2D2-45
  expect_rc 0 "start E07-R2D2-45"
  expect_out "branch: story/E07-R2D2-45-epic" "start E07-R2D2-45"
  push_packet "$d" E12-34-key.md in_progress
  wt "$d" start E12-34
  expect_rc 0 "start E12-34 (a key, not epic E12)"
  expect_out "branch: story/E12-34-key" "start E12-34"
  wt "$d" path E12-34
  expect_rc 0 "path E12-34 (the branch E12-34-key is the story's)"
  for bad in 2X-1 _A-1; do
    wt "$d" start "$bad"
    expect_rc 1 "start $bad"
    expect_out "ID '$bad' should look like US-007" "start $bad"
  done
  run env -C "$d.wt/E07-R2D2-45-epic" bash .harness/deviation-scan
  expect_out "story packet = docs/stories/epics/E07-x/R2D2-45-epic.md" "deviation-scan (story/E07-R2D2-45-epic)"
  run env -C "$d.wt/E12-34-key" bash .harness/deviation-scan
  expect_out "story packet = docs/stories/E12-34-key.md" "deviation-scan (story/E12-34-key)"
}

# A tracker key may hold '_', so the evidence check reads PROJ-1's matrix row
# only where no letter, digit or '_' comes before it: MY_PROJ-1's row is not it.
case_story_id_tracker_keys_matrix_row() {
  local d; new_repo d
  mkdir -p "$d/scripts" "$d/docs/stories" "$d/src"
  cp "$BASE/scripts/harness-check.sh" "$BASE/scripts/validate.sh" "$BASE/scripts/list-packets.sh" "$d/scripts/"
  printf 'a = 1\n' > "$d/src/a.py"
  ev_packet "$d/docs/stories/PROJ-1-crash.md" in_progress src/a.py
  printf 'start\n' > "$d/docs/stories/PROJ-1-crash.workpad.md"
  printf '## Matrix\n\n| Story | Contract |\n| --- | --- |\n| MY_PROJ-1 (other) | old |\n| PROJ-1 (crash) | old |\n' > "$d/docs/TEST_MATRIX.md"
  ev_commit "$d" work
  ev_packet "$d/docs/stories/PROJ-1-crash.md" human_review src/a.py
  ev_commit "$d" present
  printf 'a = 2\n' > "$d/src/a.py"
  sed -i 's/other) | old/other) | new/' "$d/docs/TEST_MATRIX.md"
  printf 'again\n' >> "$d/docs/stories/PROJ-1-crash.workpad.md"
  run bash "$d/scripts/harness-check.sh"
  expect_out "warn: evidence: docs/stories/PROJ-1-crash.md: in human_review, but src/a.py changed after its docs/TEST_MATRIX.md row" "harness-check (only MY_PROJ-1's row renewed)"
}

# US-102 (ledger correction-logged-as-note-not-deviation): a commit naming a
# story changed a file outside its Declared Files with no deviation, and only a
# later supervise pass noticed. Paths outside src/ keep the scan's other checks
# quiet, so only the Declared Files check speaks.
case_deviation_scan_declared_files() {
  local d s w wp c w1 w2 crossing real_awk
  d="$(mk_scan_repo)"; s="$d/docs/stories"; wp="$s/US-901-demo.workpad.md"
  mkdir -p "$d/tools" "$d/docs" "$s/epics/E07-x"
  mk_scan_packet "$s/US-901-demo.md" in_progress scripts/a.sh tools/
  mk_scan_packet "$s/US-902-other.md" "done" scripts/b.sh
  mk_scan_packet "$s/epics/E07-x/US-907-e.md" "done" scripts/e.sh
  git -C "$d" add -A
  gcommit "$d" story
  printf '# W\n\nHEAD: %s\n\n## Deviations\n\nNone.\n' "$(git -C "$d" rev-parse --short HEAD)" > "$wp"
  git -C "$d" add -A
  gcommit "$d" "docs(US-901): start"
  # Declared, under a declared folder, the story's own files, the records files.
  for c in scripts/a.sh tools/x.sh docs/TEST_MATRIX.md docs/GARDEN_LEDGER.md docs/HARNESS_BACKLOG.md docs/stories/US-901-demo.md; do
    printf 'x\n' >> "$d/$c"
  done
  printf 'more\n' >> "$wp"
  git -C "$d" add -A
  gcommit "$d" "feat(US-901): declared work"
  # No story ID (a scope that is not one): skipped.
  printf 'x\n' > "$d/scripts/free.sh"
  git -C "$d" add -A
  gcommit "$d" "chore(scripts): tidy"
  # A merge whose subject names the story: not read; its side commit names none.
  git -C "$d" checkout -q -b side
  printf 'x\n' > "$d/scripts/m.sh"
  git -C "$d" add -A
  gcommit "$d" "chore: side"
  git -C "$d" checkout -q main
  git -C "$d" -c user.name=tests -c user.email=tests@example.invalid merge -q --no-ff -m "feat(US-901): merge side" side
  # Two stories: declared in either passes; in neither fails.
  printf 'x\n' > "$d/scripts/b.sh"; printf 'x\n' > "$d/scripts/d.sh"
  git -C "$d" add -A
  gcommit "$d" "fix(US-901, US-902): shared"
  printf 'x\n' > "$d/scripts/c.sh"
  git -C "$d" add -A
  gcommit "$d" "feat(US-901)!: crossing"
  crossing="$(git -C "$d" rev-parse HEAD)"
  printf 'x\n' > "$d/scripts/g.sh"
  git -C "$d" add -A
  gcommit "$d" "feat(US-999): ghost"
  # A rename counts as its new path (declared folder), a delete as its path
  # (undeclared: fails); the story's <ID>-artifacts/ folder is its own.
  mkdir -p "$s/US-901-artifacts"; printf 'r\n' > "$s/US-901-artifacts/run.txt"
  git -C "$d" mv scripts/free.sh tools/free.sh
  git -C "$d" rm -q scripts/m.sh
  git -C "$d" add -A
  gcommit "$d" "feat(US-901): move, drop, record"
  # A lower-case epic prefix names the epic story, as a lower-case ID does.
  printf 'x\n' > "$d/scripts/e.sh"; printf 'x\n' > "$d/scripts/f.sh"
  git -C "$d" add -A
  gcommit "$d" "fix(e07-us-907): epic"
  w="deviation-scan (story commits outside Declared Files)"
  run bash "$d/.harness/deviation-scan"
  expect_rc 1 "$w"
  expect_out "changed scripts/c.sh, which is not in the Declared Files of US-901" "$w"
  expect_out "changed scripts/d.sh, which is not in the Declared Files of US-901 or US-902" "$w"
  expect_out "note: deviation-scan: US-999 (named by" "$w"
  expect_out "changed scripts/m.sh, which is not in the Declared Files of US-901" "$w"
  expect_out "changed scripts/f.sh, which is not in the Declared Files of E07-US-907" "$w"
  expect_out "7 commit(s) naming a story checked, 2 without a story ID skipped" "$w"
  for c in scripts/a.sh tools/x.sh docs/TEST_MATRIX.md docs/GARDEN_LEDGER.md docs/HARNESS_BACKLOG.md \
           docs/stories/US-901-demo.md docs/stories/US-901-demo.workpad.md scripts/b.sh scripts/free.sh \
           tools/free.sh docs/stories/US-901-artifacts/run.txt scripts/e.sh scripts/g.sh; do
    expect_no_out "changed $c," "$w"
  done
  # Commits already on the remote's default branch are not read again.
  git -C "$d" update-ref refs/remotes/origin/main "$crossing"
  run bash "$d/.harness/deviation-scan"
  expect_out "changed scripts/m.sh, which" "deviation-scan (commits on origin/main left out)"
  expect_no_out "changed scripts/c.sh," "deviation-scan (commits on origin/main left out)"
  expect_no_out "changed scripts/d.sh," "deviation-scan (commits on origin/main left out)"
  expect_out "3 commit(s) naming a story checked, 0 without a story ID skipped, 6 already on origin/main left out." "deviation-scan (commits on origin/main left out)"
  # A range wholly on the remote says that nothing was checked.
  git -C "$d" update-ref refs/remotes/origin/main HEAD
  run bash "$d/.harness/deviation-scan"
  expect_out "Declared Files: nothing checked — all 9 commit(s) of the range are already on origin/main" "deviation-scan (whole range on origin/main)"
  git -C "$d" update-ref -d refs/remotes/origin/main
  # An entry only in an HTML comment, or naming a longer path, does not count.
  w1="### D1 — c  (status: open)
- Actual: added scripts/c.sh.bak"
  w2="### D2 — shared  (status: ratified)
- Actual: scripts/d.sh and \`scripts/c.sh\` added for both stories"
  printf '\n<!--\n### D9 — x  (status: open)\n- scripts/c.sh scripts/d.sh\n-->\n%s\n' "$w1" >> "$wp"
  # Only entries under ## Deviations count, not a D<n> heading under ## Notes.
  printf '\n## Notes\n\n### D7 — n  (status: open)\n- scripts/c.sh\n' >> "$wp"
  run bash "$d/.harness/deviation-scan"
  expect_rc 1 "deviation-scan (deviation in a comment, under Notes, or a longer path)"
  expect_out "changed scripts/c.sh, which" "deviation-scan (deviation in a comment, under Notes, or a longer path)"
  # Named by an entry: passes, with CRLF packets and workpad too.
  printf '\n## Deviations\n\n%s\n- Also: scripts/m.sh dropped.\n' "$w2" >> "$wp"
  printf '# W\n\n## Deviations\n\n### D1 — f  (status: ratified)\n- scripts/f.sh\n' > "$s/epics/E07-x/US-907-e.workpad.md"
  to_crlf "$wp"; to_crlf "$s/US-901-demo.md"; to_crlf "$s/US-902-other.md"
  run bash "$d/.harness/deviation-scan"
  expect_rc 0 "deviation-scan (crossings named by a deviation, CRLF)"
  expect_out "deviation-scan: clean." "deviation-scan (crossings named by a deviation, CRLF)"
  expect_out "note: deviation-scan: US-999 (named by" "deviation-scan (crossings named by a deviation, CRLF)"
  # A failed read of the commits is a failure, never `clean.`
  real_awk="$(command -v awk)"; mkdir -p "$d/shim"
  printf '#!/bin/sh\ncase "$*" in *nstory*) exit 3 ;; esac\nexec "%s" "$@"\n' "$real_awk" > "$d/shim/awk"
  chmod +x "$d/shim/awk"
  run env PATH="$d/shim:$PATH" bash "$d/.harness/deviation-scan"
  expect_rc 2 "deviation-scan (the commit check fails to run)"
  expect_out "FAIL — could not check the story commits" "deviation-scan (the commit check fails to run)"
  expect_no_out "deviation-scan: clean." "deviation-scan (the commit check fails to run)"
  # So does a git log that fails (a base that is not a commit).
  run env -C "$d" DEVIATION_BASE=deadbeef bash .harness/deviation-scan
  expect_rc 2 "deviation-scan (DEVIATION_BASE=deadbeef)"
  expect_out "FAIL — could not check the story commits of deadbeef..HEAD" "deviation-scan (DEVIATION_BASE=deadbeef)"
  expect_no_out "deviation-scan: clean." "deviation-scan (DEVIATION_BASE=deadbeef)"
  # Findings from the other checks still exit 1 when the commit check fails.
  mkdir -p "$d/src"; printf '// HACK: later\n' > "$d/src/undeclared.ts"
  git -C "$d" add -A
  gcommit "$d" "chore: undeclared source"
  run env PATH="$d/shim:$PATH" bash "$d/.harness/deviation-scan"
  expect_rc 1 "deviation-scan (findings, and the commit check fails to run)"
  expect_out "FAIL — could not check the story commits" "deviation-scan (findings, and the commit check fails to run)"
}

# The evidence check skips a row that names another epic (E02-US-5). An epic is
# a whole token before "-<letter>": the E1 inside CODE1-5, the E2 of E2E-3 and
# the E12 of the key E12-34 are not epics, so the story's renewed row counts.
case_story_id_tracker_keys_epic_row() {
  local d s t; new_repo d; s="$d/docs/stories/epics/E07-x"
  mkdir -p "$d/scripts" "$s" "$d/src"
  cp "$BASE/scripts/harness-check.sh" "$BASE/scripts/validate.sh" "$BASE/scripts/list-packets.sh" "$d/scripts/"
  printf '## Matrix\n\n| Story | Contract |\n| --- | --- |\n' > "$d/docs/TEST_MATRIX.md"
  for t in CODE1-5 E2E-3 US-5 US-6; do
    printf 'a = 1\n' > "$d/src/$t.py"
    ev_packet "$s/$t-crash.md" in_progress "src/$t.py"
    printf 'start\n' > "$s/$t-crash.workpad.md"
    printf '| %s (crash) | old |\n' "$t" >> "$d/docs/TEST_MATRIX.md"
  done
  printf '| E02-US-6 (other epic) | old |\n' >> "$d/docs/TEST_MATRIX.md"
  sed -i 's/^| US-5 (crash) | old |$/| US-5 (crash), after E12-34 | old |/' "$d/docs/TEST_MATRIX.md"
  ev_commit "$d" work
  for t in CODE1-5 E2E-3 US-5 US-6; do ev_packet "$s/$t-crash.md" human_review "src/$t.py"; done
  ev_commit "$d" present
  for t in CODE1-5 E2E-3 US-5 US-6; do
    printf 'a = 2\n' > "$d/src/$t.py"
    printf 'again\n' >> "$s/$t-crash.workpad.md"
  done
  sed -i -e 's/^| \(CODE1-5\|E2E-3\) (crash) | old |$/| \1 (crash) | new |/' \
    -e 's/^| US-5 (crash), after E12-34 | old |$/| US-5 (crash), after E12-34 | new |/' \
    -e 's/^| E02-US-6 (other epic) | old |$/| E02-US-6 (other epic) | new |/' "$d/docs/TEST_MATRIX.md"
  run bash "$d/scripts/harness-check.sh"
  for t in CODE1-5 E2E-3 US-5; do
    expect_no_out "warn: evidence: docs/stories/epics/E07-x/$t-crash.md" "harness-check ($t's row renewed)"
  done
  expect_out "warn: evidence: docs/stories/epics/E07-x/US-6-crash.md: in human_review, but src/US-6.py changed after its docs/TEST_MATRIX.md row" "harness-check (only E02-US-6's row renewed)"
}

ALL_CASES=(
  scout_hook_wrapper scout_install_merge scout_install_refusals scout_install_modes
  scout_registered_command scout_install_status scout_python_isolated
  python_streams_code_page
  scout_enrich_real_payloads scout_enrich_languages
  scout_enrich_same_name scout_enrich_targets scout_enrich_never_downloads
  scout_enrich_absolute_paths scout_enrich_top_level
  scout_enrich_kotlin_declarations
  scout_enrich_budget scout_enrich_degrades
  evidence_stale_warns evidence_stale_silent evidence_stale_other_story
  evidence_stale_bundle_and_quick evidence_stale_hook_subfolder
  validate_quick_reports_both
  validate_quick_hook_fails_and_usage
  validate_could_not_run_exit_code
  validate_unedited_examples
  validate_hook_maps_tool_exit2
  validate_skip_nonzero
  validate_skip_reason
  validate_skip_line_counted
  validate_na_line_counted
  validate_no_skip_line
  validate_skip_line_fails
  epic_packet_missing_status
  crlf_manifest_and_packet
  no_committed_crlf
  budget_non_numeric
  decision_citation
  story_id_citation
  citation_unreadable_file
  status_gate_pending_evidence
  status_gate_backlog_claim
  status_gate_roadmap_claim
  status_gate_pending_spellings
  status_gate_pending_in_review
  status_hints_follow_state_machine
  status_gate_backlog_spellings
  status_gate_roadmap_spellings
  backlog_budget_and_archive
  deviation_scan_main_workpad_base
  deviation_scan_untracked_markers
  deviation_scan_fallback_base
  deviation_scan_epic_branch
  deviation_scan_top_level_shared_id
  manifest_local_only_and_missing
  manifest_skill_file_missing
  manifest_script_not_shipped wsl_gate_copy_and_exit_codes
  seed_list_matches_manifest
  install_fresh_and_idempotent
  install_merge_keeps_own_content
  install_update_keeps_seeds
  install_update_needs_install
  install_update_current_claude_block
  install_update_names_local_edits
  install_update_names_claude_block
  install_update_backup_fails
  install_update_names_retired_files
  install_update_without_history
  install_without_terminal
  install_tilde_target
  install_drive_target
  install_gitattributes_every_mode
  install_gitattributes_merge
  install_gitattributes_symlink
  install_gitattributes_manifest
  install_survives_windows_commit
  harness_check_hook_exec_bit
  harness_check_hook_symlink
  harness_check_hook_precommit
  harness_check_skill_frontmatter
  validate_hook_not_executable
  secret_scan_staged
  secret_scan_superset_of_old_regex
  secret_scan_range
  secret_scan_range_history
  secret_scan_staged_deletion
  secret_scan_quoted_paths
  secret_scan_hostile_config
  secret_scan_mixed_case
  secret_scan_fail_closed
  commit_lint_valid
  commit_lint_type
  commit_lint_length
  commit_lint_why
  commit_lint_usage
  skills_call_scripts
  new_story_paths
  templates_no_boilerplate
  harness_check_packet_rules
  open_deviation_entries_fail
  open_deviation_text_passes
  open_deviation_in_doubt_fails
  story_worktree_start
  story_worktree_start_epic
  story_worktree_start_errors
  story_worktree_start_blocked
  story_worktree_blocked_by_ids
  story_worktree_blocked_by_format
  story_worktree_remove
  story_worktree_scan_parallel
  story_worktree_remove_hidden_work
  story_worktree_landed_is_remote
  story_worktree_resume
  story_worktree_packet_lookup
  deviations_locations_and_fields
  deviations_skip_comments_and_fences
  deviations_heading_forms
  deviations_wrapped_fields
  deviations_unknown_status
  deviations_filter_status
  deviations_filter_story
  deviations_filter_invariant
  deviations_usage_and_help
  deviations_empty
  deviations_read_only
  deviations_single_awk
  doctor_clean_install doctor_lists_problems doctor_cannot_run doctor_drift_from_source doctor_in_terminal
  deviations_fence_shapes
  deviations_warn_unread
  deviations_warn_unclosed_and_reset
  deviations_warn_in_section
  story_worktree_remove_links
  story_worktree_remove_volume_junction
  story_worktree_remove_unreadable_junction
  story_worktree_remove_nested
  story_worktree_remove_nested_repo
  story_worktree_remove_other_branch
  story_worktree_start_main_tree
  story_worktree_remove_leftover
  story_worktree_remove_lists_ignored
  story_worktree_remove_checks_first
  story_worktree_remove_scan_fails
  story_worktree_remove_ambiguous_id
  story_worktree_top_level_shared_id
  story_worktree_start_origin_head
  story_worktree_remove_late_commit
  story_worktree_remove_moved_away
  story_worktree_remove_mount_point
  story_worktree_remove_worktree_refs
  harness_check_rare_messages
  deviation_scan_rare_messages
  deviation_scan_without_git
  new_story_refusals
  story_worktree_rare_messages
  packet_listers_agree
  status_gate_claim_any_id_shape
  evidence_stale_any_id_shape
  evidence_stale_bundle_document_id_name
  packet_lister_ids
  story_id_shape_one
  install_arguments
  install_source_problems
  install_remote_source
  install_piped_ignores_cwd_checkout
  trace_check_fails
  harness_check_duplicate_ids
  new_story_id_in_use
  git_mode_absent_is_ff
  git_mode_unknown_fails_closed
  new_story_pr_mode
  story_worktree_pr_mode
  git_mode_blanks_and_encoding
  git_mode_reader_one
  story_worktree_empty_slug
  story_worktree_pr_remote_branch
  story_worktree_pr_merged_main_moved
  story_worktree_pr_merge_driver
  story_worktree_pr_gh_ignored
  story_worktree_pr_whitespace_change
  story_worktree_ff_refuses_squash
  deviations_many_workpads
  install_precopy_tar_fails
  install_update_hash_object_fails
  harness_check_linked_epics
  story_worktree_remove_mount_fallback
  doctor_drift_cannot_run
  script_conventions
  script_conventions_more
  script_conventions_comments
  cdpath_root_lookup
  story_worktree_remove_git_dir_entries
  install_update_byte_fallbacks
  deviation_scan_index_and_base
  doctor_optin_by_structure
  optin_settings_documented
  story_id_tracker_keys
  story_id_tracker_keys_worktree
  story_id_tracker_keys_matrix_row
  deviation_scan_declared_files
  story_id_tracker_keys_epic_row
  doctor_reports_optout_rungs
  doctor_optout_matches_validate
  commit_lint_story_scope
  commit_lint_story_scope_off_branch
  commit_lint_breaking_marker
  commit_lint_epic_scope_scan
)

if [ -n "${TESTS_ONLY:-}" ]; then
  read -r -a CASES <<< "$TESTS_ONLY"
  for c in "${CASES[@]}"; do
    declare -F "case_$c" >/dev/null || { printf 'Error: unknown case %s\n' "$c" >&2; exit 2; }
  done
else
  # A case_* function (case_fail is the helper) that is not listed would be
  # skipped without a word.
  # Builtins and a file, not a pipe of four processes (US-092).
  declare -A LISTED=([fail]=1)
  for c in "${ALL_CASES[@]}"; do LISTED[$c]=1; done
  declare -F > "$WORK/functions"
  unlisted=""
  while read -r _ _ c; do
    case "$c" in case_*) [ -n "${LISTED[${c#case_}]:-}" ] || unlisted+="${c#case_} " ;; esac
  done < "$WORK/functions"
  if [ -n "$unlisted" ]; then
    printf 'Error: not in ALL_CASES, so never run: %s- add each name to ALL_CASES in tests/run.sh\n' "$unlisted" >&2
    exit 2
  fi
  CASES=("${ALL_CASES[@]}")
fi
if [ "${#CASES[@]}" -eq 0 ]; then
  printf 'Error: TESTS_ONLY selects no case, so nothing would be checked\n' >&2
  exit 2
fi
# --- Message trace (full runs only) ----------------------------------------------
# Each bash that runs a gate script traces its own lines to a file. After the
# cases, every message a gate script can print must have been printed by some
# case, or be in UNTESTED_MESSAGES with the reason no case can print it.
# Files and the functions that print their messages:
GATE_MESSAGES=(
  "scripts/validate.sh:fail|err|cannot_run"
  "scripts/harness-check.sh:viol|warn"
  "scripts/new-story.sh:fail"
  "scripts/story-worktree.sh:fail|usage"
  "scripts/install-harness.sh:fail|warn_stop"
  ".harness/deviation-scan.example:note"
  "scripts/harness-doctor.sh:die|problem"
  "tests/script-conventions.sh:viol|cannot_run"
)
# <file name>|<text on the message's line>: messages no case prints, and why.
UNTESTED_MESSAGES=(
  "story-worktree.sh|cannot read \$p."                       # a file without read access: Windows cannot make one
  "install-harness.sh|Target directory is not writable"       # a folder without write access: as above
  "install-harness.sh|Target parent directory is not writable" # as above
  "install-harness.sh|installation stopped by user."         # needs a terminal
  "install-harness.sh|unknown choice:"                       # needs a terminal
  "install-harness.sh|curl is required"                      # needs a PATH without curl, which also holds git and bash
  "story-worktree.sh||| fail \"cannot read \$1.\""              # the worktree path was entered a moment before
  "story-worktree.sh|could not read /proc/self/mountinfo"      # needs a Linux /proc that hides the file
  "story-worktree.sh|could not list the refs/worktree/ refs"   # needs for-each-ref to fail inside a valid worktree
  "harness-doctor.sh|problem with a fix: a rung hook"          # a line of the --help text, not a message
  "harness-doctor.sh|cannot find the repository root"          # needs cd or pwd to fail on the script's own folder
  "harness-doctor.sh|cannot enter --source"                    # a folder without search access: Windows cannot make one
)
# Messages only a run off Windows prints (its mount cases are n/a on Windows).
# Off Windows each must be printed like any other.
POSIX_ONLY_MESSAGES=(
  "story-worktree.sh|is a mount point inside"
  "story-worktree.sh|could not list the mount points with mount"
)
# Messages only a run on Windows prints (its junction cases are n/a elsewhere).
# On Windows each must be printed like any other.
WINDOWS_ONLY_MESSAGES=(
  "story-worktree.sh|is a junction or a mount point this script cannot unlink"
  "story-worktree.sh|could not list the junctions in"
  "story-worktree.sh|is a link, but git tracks files there"  # on Linux the other letter case is another, untracked name
)
TRACE=""
if [ -z "${TESTS_ONLY:-}" ] || [ -n "${TESTS_TRACE:-}" ]; then
  TRACE="$WORK/trace"
  mkdir -p "$TRACE"
  # Sourced by every non-interactive bash; the installed copy of deviation-scan
  # has no .example suffix.
  cat > "$WORK/trace-env.sh" <<'EOF'
case "${0##*/}" in
  validate.sh|harness-check.sh|new-story.sh|story-worktree.sh|install-harness.sh|deviation-scan|harness-doctor.sh|script-conventions.sh)
    exec {__trace_fd}>>"$TESTS_TRACE_DIR/$$.$RANDOM"
    BASH_XTRACEFD=$__trace_fd
    PS4='+${BASH_SOURCE##*/}:${LINENO}: '
    set -x ;;
esac
EOF
  export BASH_ENV="$WORK/trace-env.sh" TESTS_TRACE_DIR="$TRACE"
fi

# cut140 <text>: sets REPLY to the first 140 bytes of <text>, as cut -c1-140.
cut140() { local LC_ALL=C; REPLY="${1:0:140}"; }

# Prints one line per message no case printed and per stale UNTESTED_MESSAGES
# entry; reads the traces of this run.
check_messages() {
  local spec f fns base n text fn entry hit win re line all=""
  # A lookup table, not one grep per message: each process is slow on Git Bash.
  declare -A accepted=() named=() fired=()
  # Only the traced lines that call a message function: one grep over the
  # trace files, whose output is small, where cat, grep, sed and sort carried
  # every traced line (US-092).
  for spec in "${GATE_MESSAGES[@]}"; do all+="${all:+|}${spec#*:}"; done
  while IFS= read -r line; do
    line="${line#"${line%%[!+]*}"}"
    case "$line" in *[!a-z_]) line="${line%?}" ;; esac
    case "$line" in deviation-scan:*) line="deviation-scan.example:${line#deviation-scan:}" ;; esac
    [ -z "$line" ] || fired[$line]=1
  done < <(LC_ALL=C exec grep -rhaoE "^\++[A-Za-z0-9._-]+:[0-9]+: ($all)([^a-z_]|\$)" "$TRACE" 2>/dev/null)
  for spec in "${GATE_MESSAGES[@]}"; do
    f="${spec%%:*}" fns="${spec#*:}" base="${f##*/}"
    re="(^[[:space:]]*|[;&|{(] *|then +|else +|do +|\) *)($fns) "
    while IFS=: read -r n text; do
      [[ "$text" =~ ^($fns)\(\) ]] && continue  # the function's own definition
      [[ "$text" =~ ^[[:space:]]*# ]] && continue
      [[ "$text" =~ $re ]] || continue
      fn="${BASH_REMATCH[2]}"
      hit=""
      for entry in "${UNTESTED_MESSAGES[@]}"; do
        if [ "${entry%%|*}" = "$base" ] && [[ "$text" == *"${entry#*|}"* ]]; then hit="$entry"; fi
      done
      win=""
      for entry in "${WINDOWS_ONLY_MESSAGES[@]}"; do
        if [ "${entry%%|*}" = "$base" ] && [[ "$text" == *"${entry#*|}"* ]]; then win="$entry"; named[$entry]=1; fi
      done
      posix=""
      for entry in "${POSIX_ONLY_MESSAGES[@]}"; do
        if [ "${entry%%|*}" = "$base" ] && [[ "$text" == *"${entry#*|}"* ]]; then posix="$entry"; named[$entry]=1; fi
      done
      if [ -n "${fired["$base:$n: $fn"]:-}" ]; then
        if [ -n "$hit" ]; then accepted[$hit]=1; printf 'FAIL: message trace: %s:%s is printed by a case now; remove it from UNTESTED_MESSAGES\n' "$f" "$n"; fi
      elif [ -n "$hit" ]; then
        accepted[$hit]=1
      elif [ -n "$win" ] && ! is_windows; then
        :
      elif [ -n "$posix" ] && is_windows; then
        :
      else
        # The line without its indent, cut to 140 bytes, as sed and cut did,
        # with no process (a run of one case lists most messages here).
        line="${text#"${text%%[![:space:]]*}"}"
        cut140 "$line"
        printf 'FAIL: message trace: %s:%s: no case prints this message; add a case, or add it to UNTESTED_MESSAGES with the reason:\n    %s\n' \
          "$f" "$n" "$REPLY"
      fi
    done < <(exec grep -nE "$re" "$ROOT/$f")
  done
  for entry in "${UNTESTED_MESSAGES[@]}"; do
    [ -n "${accepted[$entry]:-}" ] || printf 'FAIL: message trace: UNTESTED_MESSAGES entry "%s" names no untested message; remove it\n' "$entry"
  done
  for entry in "${WINDOWS_ONLY_MESSAGES[@]}"; do
    [ -n "${named[$entry]:-}" ] || printf 'FAIL: message trace: WINDOWS_ONLY_MESSAGES entry "%s" names no message; remove it\n' "$entry"
  done
  for entry in "${POSIX_ONLY_MESSAGES[@]}"; do
    [ -n "${named[$entry]:-}" ] || printf 'FAIL: message trace: POSIX_ONLY_MESSAGES entry "%s" names no message; remove it\n' "$entry"
  done
}

JOBS="${TESTS_JOBS:-8}"
case "$JOBS" in ''|*[!0-9]*|0) printf 'Error: TESTS_JOBS must be a positive whole number\n' >&2; exit 2 ;; esac
case "${TESTS_TIMES:-1}" in ''|*[!0-9]*|0) printf 'Error: TESTS_TIMES must be a positive whole number\n' >&2; exit 2 ;; esac

# Each case runs in one background subshell; the driver reaps it with wait -n
# -p and keeps its exit code and wall time in memory: no bookkeeping process
# or file per case (US-090).
declare -A CASE_OF=() CASE_T0=() CASE_RC=() CASE_MS=()
start_case() {  # $1 = case name; runs it in the background
  local c="$1"
  (
    set -e
    CASE_MSG="$WORK/$c.msg"
    trap 'printf "line %s: %s\n" "$LINENO" "$BASH_COMMAND" > "$CASE_MSG"' ERR
    "case_$c"
  ) > "$WORK/$c.log" 2>&1 &
  CASE_OF[$!]="$c" CASE_T0[$c]="$EPOCHREALTIME"
}

# reap_case: waits for the next case to end and records its exit code and wall
# time; returns 1 when no background job is left. A process that is not a case
# (a template build) is skipped.
reap_case() {
  local pid="" rc c
  while :; do
    if wait -n -p pid; then rc=0; else rc=$?; fi
    [ -n "$pid" ] || return 1
    c="${CASE_OF[$pid]:-}"
    [ -n "$c" ] && break
    pid=""
  done
  unset "CASE_OF[$pid]"
  elapsed_ms "${CASE_T0[$c]}"
  CASE_RC[$c]="$rc" CASE_MS[$c]="$REPLY"
}

elapsed_ms() {  # $1 = an earlier $EPOCHREALTIME; sets REPLY to the milliseconds since
  local now="$EPOCHREALTIME" s0 f0 s1 f1
  s0="${1%[.,]*}" f0="${1#*[.,]}" s1="${now%[.,]*}" f1="${now#*[.,]}"
  printf -v REPLY '%d' "$(( (s1 - s0) * 1000 + (10#$f1 - 10#$f0) / 1000 ))"
}

# slurp <file>: sets REPLY to the file's text without its trailing newlines,
# as $(cat <file>) did, with no process.
slurp() {
  REPLY=""
  IFS= read -r -d '' REPLY < "$1" || true
  REPLY="${REPLY%"${REPLY##*[!$'\n']}"}"
}

# The slowest cases start first, so the run does not end waiting on one of
# them: the 40 slowest of a Git Bash run (US-090), slowest first. The other
# cases follow in the order of CASES, as does the summary below.
SLOW_FIRST=(
  story_worktree_blocked_by_format trace_check_fails install_gitattributes_merge
  scout_install_modes status_gate_pending_in_review scout_install_merge
  install_update_names_claude_block story_worktree_remove_scan_fails
  story_worktree_rare_messages install_update_names_local_edits
  doctor_drift_from_source deviation_scan_epic_branch evidence_stale_warns
  story_worktree_landed_is_remote story_worktree_remove_hidden_work
  story_id_citation story_worktree_top_level_shared_id story_worktree_remove_links
  install_update_keeps_seeds install_update_hash_object_fails
  story_worktree_remove_checks_first install_gitattributes_symlink
  evidence_stale_other_story harness_check_hook_symlink
  story_worktree_remove_late_commit evidence_stale_any_id_shape
  status_gate_roadmap_claim validate_quick_reports_both scout_install_refusals
  crlf_manifest_and_packet harness_check_rare_messages story_worktree_start_blocked
  install_remote_source story_worktree_blocked_by_ids scout_install_status
  story_worktree_remove scout_hook_wrapper seed_list_matches_manifest
  packet_listers_agree wsl_gate_copy_and_exit_codes
)
declare -A SELECTED=() FIRST=()
for c in "${CASES[@]}"; do SELECTED[$c]=1; done
ORDER=()
for c in "${SLOW_FIRST[@]}"; do
  # A renamed case would silently lose its place.
  declare -F "case_$c" >/dev/null || { printf 'Error: SLOW_FIRST in tests/run.sh names %s, which is no case\n' "$c" >&2; exit 2; }
  if [ -n "${SELECTED[$c]:-}" ] && [ -z "${FIRST[$c]:-}" ]; then ORDER+=("$c"); FIRST[$c]=1; fi
done
for c in "${CASES[@]}"; do if [ -z "${FIRST[$c]:-}" ]; then ORDER+=("$c"); fi; done

# The templates (see "Templates of the costliest fixtures"), built in the
# background. Each read end closes when its build ends; the started template
# is built from a copy of the wt one.
tpl_build() {  # $1 = template name; writes the built paths to $WORK/tpl-$1.path
  local CASE_MSG="$WORK/tpl-$1.msg" paths d
  # A build makes its own scan repo: waiting for that template would only
  # delay the wt build, which the slowest case waits for.
  unset "TPL_FD_$1" TPL_FD_scan
  {
    case "$1" in
      scan) paths="$(mk_scan_repo)" ;;
      evidence) paths="$(mk_evidence_repo)" ;;
      wt) paths="$(mk_wt_repo)" ;;
      started) paths="$(mk_started_repo)" ;;
      # Packed, the history copies as two files, not hundreds.
      update) mk_update_repos; git -C "$D" repack -a -d -q; paths="$D"$'\n'"$T" ;;
      installed) new_fixture d; slim_manifest "$d"; paths="$(mk_installed_repo "$d")" ;;
    esac
    printf '%s\n' "$paths" > "$WORK/tpl-$1.path"
  } > "$WORK/tpl-$1.log" 2>&1
}
TPL_FDS=()
if [ "${#CASES[@]}" -gt 1 ]; then  # for one case, a template would only add the copy
  tpl_base
  exec {TPL_FD_wt}< <(tpl_build wt)
  exec {TPL_FD_started}< <(read -r -u "$TPL_FD_wt" _ || true; tpl_build started)
  exec {TPL_FD_update}< <(tpl_build update)
  exec {TPL_FD_installed}< <(tpl_build installed)
  exec {TPL_FD_scan}< <(tpl_build scan)
  exec {TPL_FD_evidence}< <(tpl_build evidence)
  TPL_FDS=("$TPL_FD_wt" "$TPL_FD_started" "$TPL_FD_update" "$TPL_FD_installed" "$TPL_FD_scan" "$TPL_FD_evidence")
fi

elapsed_ms "$T_START"; T_SETUP="$REPLY" T_CASES="$EPOCHREALTIME"
running=0
for c in "${ORDER[@]}"; do
  if [ "$running" -ge "$JOBS" ]; then
    reap_case || true
    running=$((running - 1))
  fi
  start_case "$c"
  running=$((running + 1))
done
while [ "$running" -gt 0 ] && reap_case; do running=$((running - 1)); done
wait || true
# A build no case waited for may still run; its traced lines count below.
for c in "${TPL_FDS[@]}"; do read -r -u "$c" _ || true; done
elapsed_ms "$T_CASES"; T_CASES="$REPLY"

failed=0 na=0
for c in "${CASES[@]}"; do
  if [ -s "$WORK/$c.na" ]; then
    na=$((na + 1))
    slurp "$WORK/$c.na"
    printf 'n/a: %s: %s\n' "$c" "$REPLY"
  elif [ "${CASE_RC[$c]:-1}" = "0" ]; then
    printf 'ok: %s\n' "$c"
  else
    failed=$((failed + 1))
    if [ -s "$WORK/$c.msg" ]; then
      slurp "$WORK/$c.msg"
      printf 'FAIL: %s: %s\n' "$c" "$REPLY"
    else
      printf 'FAIL: %s: exited without an expectation message; log tail: %s\n' "$c" "$(tail -n 3 "$WORK/$c.log" | tr '\n' ' ')"
    fi
  fi
done

untested="" T_TRACE="$EPOCHREALTIME"
if [ -n "$TRACE" ]; then
  untested="$(check_messages)"
  [ -z "$untested" ] || printf '%s\n' "$untested"
fi
elapsed_ms "$T_TRACE"; T_TRACE="$REPLY"

if [ -n "${TESTS_TIMES:-}" ]; then
  printf '\ntests/run.sh: wall ms: setup %s, cases %s (%s in parallel), message trace %s; the %s slowest case(s):\n' \
    "$T_SETUP" "$T_CASES" "$JOBS" "$T_TRACE" "$TESTS_TIMES"
  for c in "${!CASE_MS[@]}"; do printf 'time: %s %s\n' "${CASE_MS[$c]}" "$c"; done | sort -k2,2rn | head -n "$TESTS_TIMES"
fi

printf '\n'
if [ "$failed" -gt 0 ]; then
  printf 'tests/run.sh: %d of %d case(s) failed.\n' "$failed" "${#CASES[@]}"
  exit 1
fi
if [ -n "$untested" ]; then
  printf 'tests/run.sh: %d case(s) passed, %d not applicable here, but the message trace found %d problem(s).\n' \
    "$((${#CASES[@]} - na))" "$na" "$(grep -c '^FAIL: message trace: ' <<< "$untested")"
  exit 1
fi
if [ "$na" -gt 0 ]; then
  printf 'tests/run.sh: %d case(s) passed, %d not applicable here.\n' "$((${#CASES[@]} - na))" "$na"
else
  printf 'tests/run.sh: all %d case(s) passed.\n' "${#CASES[@]}"
fi
