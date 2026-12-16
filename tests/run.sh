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
#
# Each case works in its own temp copy of the working tree (uncommitted changes
# included) and never writes to the repository. Prints one `ok:` or `FAIL:` line
# per case. Exit 1 if any case fails, 0 otherwise.
#
set -euo pipefail
trap 'printf "tests/run.sh: error on line %s: %s\n" "$LINENO" "$BASH_COMMAND" >&2' ERR

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# --- Base fixture: a copy of the working tree --------------------------------
# Tracked and untracked-but-not-ignored files that exist on disk. This repo's
# own story packets are removed: they are not under test, and harness-check
# runs slowly on Git Bash in proportion to the number of packets.
BASE="$WORK/base"
mkdir -p "$BASE"
(
  cd "$ROOT"
  git ls-files -co --exclude-standard -z | while IFS= read -r -d '' f; do
    if [ -f "$f" ]; then printf '%s\0' "$f"; fi
  done | tar --null -T - -cf - | tar -xf - -C "$BASE"
)
rm -rf "$BASE"/docs/stories/US-* "$BASE"/docs/handoff

# --- Helpers -------------------------------------------------------------------
# A fresh git repo holding a copy of the base fixture; prints its path.
new_fixture() {
  local d
  d="$(mktemp -d "$WORK/fx.XXXXXX")"
  cp -R "$BASE/." "$d/"
  git -C "$d" init -q
  git -C "$d" config core.autocrlf false
  printf '%s\n' "$d"
}

# An empty git repo; prints its path.
new_repo() {
  local d
  d="$(mktemp -d "$WORK/repo.XXXXXX")"
  git -C "$d" init -q
  git -C "$d" config core.autocrlf false
  printf '%s\n' "$d"
}

gcommit() {  # $1 = repo, $2 = message; commits whatever is staged
  git -C "$1" -c user.name=tests -c user.email=tests@example.invalid commit -q -m "$2"
}

to_crlf() {  # $1 = file, rewritten with CRLF line endings
  local l
  while IFS= read -r l || [ -n "$l" ]; do printf '%s\r\n' "$l"; done < "$1" > "$1.crlf"
  mv "$1.crlf" "$1"
}

# run <cmd...>: sets OUT (stdout+stderr) and RC.
run() {
  if OUT="$("$@" 2>&1)"; then RC=0; else RC=$?; fi
}

# Expectation failures end the case with a message for the summary line.
case_fail() { printf '%s\n' "$*" > "$CASE_MSG"; exit 1; }
expect_rc() {  # $1 = expected exit code, $2 = what was run
  [ "$RC" -eq "$1" ] || case_fail "$2: expected exit $1, got $RC; output: $(printf '%s' "$OUT" | tail -n 3 | tr '\n' ' ')"
}
expect_out() {  # $1 = fixed string expected in OUT, $2 = what was run
  grep -qF -- "$1" <<< "$OUT" || case_fail "$2: expected output containing '$1', got: $(printf '%s' "$OUT" | tail -n 3 | tr '\n' ' ')"
}
expect_no_out() {  # $1 = fixed string that must not be in OUT, $2 = what was run
  if grep -qF -- "$1" <<< "$OUT"; then
    case_fail "$2: expected no '$1' in output, got: $(printf '%s' "$OUT" | grep -F -- "$1" | head -n 1)"
  fi
}

# --- AC2: one case per fixed gate defect ---------------------------------------

# d2f9157: `skip` + non-zero exit was reported as a pass.
case_validate_skip_nonzero() {
  local d; d="$(new_fixture)"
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

# US-025: a hook that skipped a check made the rung read `passed` like a full
# run (ledger skipped-gate-reads-green).
case_validate_skip_line_counted() {
  local d; d="$(new_fixture)"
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

case_validate_no_skip_line() {
  local d; d="$(new_fixture)"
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
  local d; d="$(new_fixture)"
  printf '#!/bin/sh\necho "skip: tool-x not installed"\nexit 4\n' > "$d/.harness/integration"
  chmod +x "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 1 "validate.sh integration (skip: line, exit 4)"
  expect_out "hook exit 4" "validate.sh integration (skip: line, exit 4)"
  expect_no_out "passed" "validate.sh integration (skip: line, exit 4)"
}

# d2f9157: packets inside docs/stories/epics/E01-*/ were never validated.
case_epic_packet_missing_status() {
  local d; d="$(new_fixture)"
  mkdir -p "$d/docs/stories/epics/E01-demo"
  printf '# US-901 Demo\n\n## Acceptance Criteria\n\n- AC1: x\n' > "$d/docs/stories/epics/E01-demo/US-901-demo.md"
  run bash "$d/scripts/harness-check.sh"
  expect_rc 1 "harness-check (epic packet without Status)"
  expect_out "docs/stories/epics/E01-demo/US-901-demo.md: missing '## Status'" "harness-check (epic packet without Status)"
}

# 8ea0076: a trailing \r on the manifest marker lines made the manifest parse
# capture nothing. MSYS gawk strips \r on read, which hides the defect on Git
# Bash; an awk shim with BINMODE=3 keeps \r there, as every other awk does.
case_crlf_manifest_and_packet() {
  local d real_awk; d="$(new_fixture)"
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
  local d n; d="$(new_fixture)"
  run env HARNESS_BUDGET_SKILL=abc bash "$d/scripts/harness-check.sh"
  expect_rc 0 "harness-check (HARNESS_BUDGET_SKILL=abc)"
  n="$(printf '%s\n' "$OUT" | grep -c "^warn: HARNESS_BUDGET_SKILL='abc' is not a whole number" || true)"
  [ "$n" -eq 1 ] || case_fail "harness-check (HARNESS_BUDGET_SKILL=abc): expected 1 'warn:' line for the bad value, got $n"
  expect_no_out "integer expression expected" "harness-check (HARNESS_BUDGET_SKILL=abc)"
  expect_no_out "over budget (abc)" "harness-check (HARNESS_BUDGET_SKILL=abc)"
}

# f6a9d40: shipped files cited decision records the installer does not ship.
case_decision_citation() {
  local d; d="$(new_fixture)"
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

# A minimal story packet. $1 = path, $2 = status, $3 = Evidence body.
mk_packet() {
  mkdir -p "$(dirname "$1")"
  printf '# Demo\n\n## Status\n\n%s\n\n## Acceptance Criteria\n\n- AC1: x\n\n## Evidence\n\n%s\n' "$2" "$3" > "$1"
}

# US-019 (ledger status-gate-prose): a done packet still read "Pending".
case_status_gate_pending_evidence() {
  local d; d="$(new_fixture)"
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
  local d; d="$(new_fixture)"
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
  local d; d="$(new_fixture)"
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

# Backlog "Status-Gate Check Misses Common Spellings": each spelling of a
# Pending Evidence line slipped past US-019. A fenced Pending is an example.
case_status_gate_pending_spellings() {
  local d id; d="$(new_fixture)"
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

# Same backlog item: Implemented / **implemented** / _implemented_ slipped past.
case_status_gate_backlog_spellings() {
  local d id; d="$(new_fixture)"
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
  local d; d="$(new_fixture)"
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
  local d id; d="$(new_fixture)"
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
# one base commit; prints its path.
mk_scan_repo() {
  local d; d="$(new_repo)"
  git -C "$d" symbolic-ref HEAD refs/heads/main
  mkdir -p "$d/.harness" "$d/docs/stories" "$d/src"
  cp "$BASE/.harness/deviation-scan.example" "$d/.harness/deviation-scan"
  printf 'base\n' > "$d/README.md"
  git -C "$d" add -A
  gcommit "$d" base
  printf '%s\n' "$d"
}

mk_scan_packet() {  # $1 = path, $2 = status, rest = declared files
  local f="$1" s="$2" fence; shift 2
  fence="$(printf '\140\140\140')"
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
  expect_rc 1 "deviation-scan (two stories in_progress)"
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
  expect_rc 1 "deviation-scan (DEVIATION_MAIN=nope)"
  expect_out "DEVIATION_MAIN 'nope' is not a commit" "deviation-scan (DEVIATION_MAIN=nope)"
}

# US-020: epics each restart at US-001, so a story branch names the epic
# (story/E07-US-007-*). Before, that branch printed "no story id — skip" rc 0.
case_deviation_scan_epic_branch() {
  local d e; d="$(mk_scan_repo)"; e="$d/docs/stories/epics"
  # E070 and E7 are bundles: bundles are found at any depth, so only an exact
  # epic match keeps them out of story/E07-*.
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
  expect_rc 1 "deviation-scan (story/E09-US-007-y, no packet in E09)"
  expect_out "no packet for US-007 in epic E09" "deviation-scan (no packet in E09)"
  git -C "$d" checkout -q -b story/US-007-plain main
  run bash "$d/.harness/deviation-scan"
  expect_rc 1 "deviation-scan (story/US-007-plain, ambiguous id)"
  expect_out "story/<epic>-US-007-<slug>" "deviation-scan (ambiguous id names the qualified branch)"
  git -C "$d" checkout -q -b story/US-011-solo main
  run bash "$d/.harness/deviation-scan"
  expect_rc 0 "deviation-scan (story/US-011-solo, unique id)"
  expect_out "story packet = docs/stories/US-011-solo.md" "deviation-scan (unique unqualified id)"
}

# 26c95be: a retired skill could ship again; a new skill could miss the manifest.
case_manifest_local_only_and_missing() {
  local d m; d="$(new_fixture)"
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
  local d m; d="$(new_fixture)"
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

case_seed_list_matches_manifest() {
  local d a m; d="$(new_fixture)"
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
  local d t; d="$(new_fixture)"; t="$(new_repo)"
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
  local d h; d="$(new_fixture)"; h="$(mktemp -d "$WORK/home.XXXXXX")"
  run env HOME="$h" bash "$d/scripts/install-harness.sh" --directory \~/proj --yes
  expect_rc 0 "install-harness.sh --directory \"~/proj\""
  [ -f "$h/proj/scripts/harness-check.sh" ] || case_fail "\"~/proj\" did not install into \$HOME/proj"
  [ ! -e "$h/~" ] || case_fail "\"~/proj\" created a literal \$HOME/~ directory"
}

# US-017: a Windows drive path was read as relative. A stub cygpath stands in
# for the real one, so the case runs on every platform.
case_install_drive_target() {
  local d s t p; d="$(new_fixture)"; s="$(mktemp -d "$WORK/stub.XXXXXX")"
  cat > "$s/cygpath" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$CYGPATH_LOG"
if [ -n "${CYGPATH_RC:-}" ]; then exit "$CYGPATH_RC"; fi
printf '%s\n' "$CYGPATH_OUT"
EOF
  chmod +x "$s/cygpath"
  for p in 'C:/proj' 'C:\proj'; do
    t="$(new_repo)"
    run env PATH="$s:$PATH" CYGPATH_LOG="$s/log" CYGPATH_OUT="$t" \
      bash "$d/scripts/install-harness.sh" --directory "$p" --yes
    expect_rc 0 "install-harness.sh --directory '$p'"
    [ -f "$t/scripts/harness-check.sh" ] || case_fail "'$p' did not install into the cygpath -u result"
    grep -qxF -- "-u $p" "$s/log" || case_fail "'$p' was not converted with cygpath -u"
  done
  # A failing cygpath stops the install; it must not fall back to $PWD.
  t="$(new_repo)"
  cd "$t"
  run env PATH="$s:$PATH" CYGPATH_LOG="$s/log" CYGPATH_RC=1 \
    bash "$d/scripts/install-harness.sh" --directory 'C:/nope' --yes
  expect_rc 1 "install-harness.sh --directory 'C:/nope' with a failing cygpath"
  expect_out "cygpath could not convert" "install-harness.sh with a failing cygpath"
  [ ! -e "$t/scripts" ] || case_fail "a failing cygpath installed into the current directory"
}

# 1f76407: override moved a consumer's own docs/ and CLAUDE.md content away.
case_install_merge_keeps_own_content() {
  local d t; d="$(new_fixture)"; t="$(new_repo)"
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
  d="$(new_fixture)"; t="$(new_repo)"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --yes
  expect_rc 0 "install-harness.sh --yes (before update)"
  for f in "${seeds[@]}" docs/templates/story.md; do printf 'project line\n' >> "$t/$f"; done
  rm "$t/docs/GARDEN_LEDGER.md"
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
  local d t; d="$(new_fixture)"; t="$(new_repo)"
  mkdir -p "$t/docs"
  printf 'own doc map\n' > "$t/docs/README.md"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --update --yes
  expect_rc 1 "install-harness.sh --update (no docs/HARNESS.md)"
  expect_out "has no docs/HARNESS.md. Install first" "install-harness.sh --update (no docs/HARNESS.md)"
  [ "$(cat "$t/docs/README.md")" = "own doc map" ] || case_fail "--update without an install changed docs/README.md"
  [ ! -e "$t/CLAUDE.md" ] && [ ! -e "$t/scripts" ] || case_fail "--update without an install wrote files"
}

# --- US-033: portable installs ---------------------------------------------------

# Cuts the manifest of fixture $1's installer to four files, so that a case can
# run it many times.
slim_manifest() {
  awk '/^done <<.EOF.$/ { print; print "docs/HARNESS.md\nscripts/README.md\nscripts/validate.sh\nscripts/harness-check.sh"; skip = 1; next }
       /^EOF$/ { skip = 0 }
       !skip' "$1/scripts/install-harness.sh" > "$1/install.slim"
  cat "$1/install.slim" > "$1/scripts/install-harness.sh"
}

attrs() {  # $1 = repo, rest = paths; prints "<path>: <attribute>: <value>" lines
  local t="$1"; shift
  git -C "$t" check-attr text eol -- "$@"
}

expect_lf_block() {  # $1 = repo, $2 = what was run
  local f want text
  [ -f "$1/.gitattributes" ] || case_fail "$2: no .gitattributes"
  [ "$(grep -c '^# HARNESS:BEGIN' "$1/.gitattributes")" = 1 ] || case_fail "$2: expected one managed block in .gitattributes"
  for f in .harness/quick .harness/lib/x.py .harness/README.md scripts/validate.sh scripts/harness-check.sh; do
    case "$f" in *.sh) text="set" ;; *) text="auto" ;; esac
    want="$f: text: $text"$'\n'"$f: eol: lf"
    [ "$(attrs "$1" "$f")" = "$want" ] || case_fail "$2: expected text $text and eol lf for $f, got: $(attrs "$1" "$f" | tr '\n' ' ')"
  done
}

# Windows checkouts gave installed scripts CRLF, which Linux bash cannot run.
# Every mode that writes must leave the block, and the block must change no
# attribute of a path the harness does not own.
case_install_gitattributes_every_mode() {
  local d t r url before mode
  local others=(app/vendor/a.js scripts/own.sh scripts/README.md docs/HARNESS.md sub/scripts/validate.sh sub/.harness/quick quick .harness-backup/x .gitattributes)
  d="$(new_fixture)"; slim_manifest "$d"
  t="$(new_repo)"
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
  t="$(new_repo)"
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
  d="$(new_fixture)"; slim_manifest "$d"
  w="$(mktemp -d "$WORK/attr.XXXXXX")"
  t="$(new_repo)"
  run bash "$d/scripts/install-harness.sh" --directory "$t" --yes
  expect_rc 0 "install-harness.sh --yes"
  block="$w/block"; cblock="$w/cblock"
  cp "$t/.gitattributes" "$block"
  cp "$block" "$cblock"; to_crlf "$cblock"

  old='# HARNESS:BEGIN\n/old.sh text eol=lf\n# HARNESS:END\n'
  mkdir "$w/crlf" "$w/no_newline" "$w/empty" "$w/old_block" "$w/old_crlf" "$w/messy"
  printf '# mine\r\n*.png binary\r\n' > "$w/crlf/in"
  { cat "$w/crlf/in"; cat "$cblock"; } > "$w/crlf/want"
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
  local d t o mode args; d="$(new_fixture)"; slim_manifest "$d"
  o="$(mktemp -d "$WORK/outside.XXXXXX")"
  t="$(new_repo)"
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
  local d t shipped pinned; d="$(new_fixture)"; t="$(new_repo)"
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
  local d t c f; d="$(new_fixture)"; t="$(new_repo)"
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
  local d r oid rungs=(quick integration e2e platform release); d="$(new_fixture)"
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

case_validate_hook_not_executable() {
  local d; d="$(new_fixture)"
  # No shebang: Git Bash derives the exec bit from it and ignores chmod.
  printf 'echo ok\n' > "$d/.harness/integration"
  chmod -x "$d/.harness/integration"
  run bash "$d/scripts/validate.sh" integration
  expect_rc 1 "validate.sh integration (hook not executable)"
  expect_out "hook '.harness/integration' exists but is not executable" "validate.sh integration (hook not executable)"
  expect_out "chmod +x .harness/integration" "validate.sh integration (hook not executable)"
  expect_out "git update-index --chmod=+x .harness/integration" "validate.sh integration (hook not executable)"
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
    mkdir -p "$r/$(dirname "$p")"
    printf 'x\n' > "$r/$p"
    git -C "$r" add -- "$p"
  done
}

case_secret_scan_staged() {
  local r p n; r="$(new_repo)"
  add_files "$r" "${SECRET_PATHS[@]}" "${CLEAN_PATHS[@]}"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 1 "secret-scan.sh --staged (secret and clean paths)"
  for p in "${SECRET_PATHS[@]}"; do expect_out "FAIL: $p matches" "secret-scan.sh --staged ($p)"; done
  for p in "${CLEAN_PATHS[@]}"; do expect_no_out "FAIL: $p " "secret-scan.sh --staged ($p)"; done
  expect_out "git restore --staged" "secret-scan.sh --staged (fix message)"
  n="$(printf '%s\n' "$OUT" | grep -c '^FAIL: ' || true)"
  [ "$n" -eq 15 ] || case_fail "secret-scan.sh --staged: expected 15 FAIL lines, got $n"
  r="$(new_repo)"
  add_files "$r" "${CLEAN_PATHS[@]}"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 0 "secret-scan.sh --staged (clean paths only)"
  expect_out "ok: secret-scan: 4 path(s) checked" "secret-scan.sh --staged (clean paths only)"
}

case_secret_scan_superset_of_old_regex() {
  local r p; r="$(new_repo)"
  add_files "$r" "${SECRET_PATHS[@]}" "${CLEAN_PATHS[@]}"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  for p in "${SECRET_PATHS[@]}" "${CLEAN_PATHS[@]}"; do
    if grep -qE "$OLD_PUSH_RE" <<< "$p"; then
      expect_out "FAIL: $p matches" "secret-scan.sh --staged ($p, matched by the old push regex)"
    fi
  done
}

case_secret_scan_range() {
  local r c1 c2; r="$(new_repo)"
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
  local r base main; r="$(new_repo)"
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
  local r base main; r="$(new_repo)"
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
  local r; r="$(new_repo)"
  add_files "$r" README.md .env; gcommit "$r" "c1"
  git -C "$r" rm -q --cached .env
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 0 "secret-scan.sh --staged (git rm --cached .env)"
}

# D4: names git would C-quote (", \, tab, newline) are still matched.
case_secret_scan_quoted_paths() {
  local r blob p n; r="$(new_repo)"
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
  local r p n base blob; r="$(new_repo)"
  add_files "$r" "${MIXED_SECRET_PATHS[@]}" "${MIXED_CLEAN_PATHS[@]}"
  run bash -c "cd '$r' && bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 1 "secret-scan.sh --staged (mixed-case secret and clean paths)"
  for p in "${MIXED_SECRET_PATHS[@]}"; do expect_out "FAIL: $p matches" "secret-scan.sh --staged ($p)"; done
  for p in "${MIXED_CLEAN_PATHS[@]}"; do expect_no_out "FAIL: $p " "secret-scan.sh --staged ($p)"; done
  n="$(printf '%s\n' "$OUT" | grep -c '^FAIL: ' || true)"
  [ "$n" -eq 14 ] || case_fail "secret-scan.sh --staged (mixed case): expected 14 FAIL lines, got $n"
  r="$(new_repo)"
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
  r="$(new_repo)"
  add_files "$r" ID_RSA
  run bash -c "cd '$r' && LC_ALL=tr_TR.UTF-8 bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 1 "secret-scan.sh --staged (ID_RSA, LC_ALL=tr_TR.UTF-8)"
  expect_out "FAIL: ID_RSA matches" "secret-scan.sh --staged (ID_RSA, LC_ALL=tr_TR.UTF-8)"
  r="$(new_repo)"
  blob="$(printf 'x\n' | git -C "$r" hash-object -w --stdin)"
  git -C "$r" update-index --add --cacheinfo "100644,$blob,"$'\xc4\xb0'"D_RSA"
  run bash -c "cd '$r' && LC_ALL=C.UTF-8 bash '$BASE/scripts/secret-scan.sh' --staged"
  expect_rc 0 "secret-scan.sh --staged (U+0130 D_RSA, LC_ALL=C.UTF-8)"
}

case_secret_scan_fail_closed() {
  local r a; r="$(new_repo)"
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

lint() {  # $1 = message text; runs commit-lint on it
  local f; f="$(mktemp "$WORK/msg.XXXXXX")"
  printf '%s' "$1" > "$f"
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
  fx="$(new_fixture)"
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
  n="$(grep -cF 'US-901-path-probe.workpad.md' "$fx/docs/stories/US-901-path-probe.md" || true)"
  [ "$n" -ge 1 ] || case_fail "normal packet does not name its workpad; expected it in ## Workpad"
  n="$(grep -cF 'US-902-path-probe/workpad.md' "$fx/docs/stories/US-902-path-probe/execplan.md" || true)"
  [ "$n" -ge 1 ] || case_fail "high-risk execplan does not name its workpad; expected it in ## Workpad"
}

# --- US-027: every packet rule of harness-check, after the one-pass rewrite ----------

# harness-check reads every packet and workpad in one awk pass. Each rule must
# still fire on its own packet, once, and the template placeholder
# "(status: open | ratified)" must not count as an open deviation.
case_harness_check_packet_rules() {
  local d s n sk want
  d="$(new_fixture)"; s="$d/docs/stories"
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

# --- US-031: one worktree per story ----------------------------------------------

# A scan repo plus story-worktree.sh and a bare origin holding main; local main
# is one unpushed commit ahead. Prints its path; worktrees go to <path>.wt.
mk_wt_repo() {
  local d e; d="$(mk_scan_repo)"; e="$d/docs/stories/epics"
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
  local d="$1"; shift
  run env -C "$d" STORY_WORKTREE_DIR="$d.wt" bash scripts/story-worktree.sh "$@"
}
wt_count() { git -C "$1" worktree list --porcelain | grep -c '^worktree '; }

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

# Two stories in_progress at once: the scan exits 1 on main, but resolves each
# worktree's own packet from its branch.
case_story_worktree_scan_parallel() {
  local d; d="$(mk_wt_repo)"
  run bash "$d/.harness/deviation-scan"
  expect_rc 1 "deviation-scan (main, two in_progress)"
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

# --- Runner --------------------------------------------------------------------------

ALL_CASES=(
  validate_skip_nonzero
  validate_skip_line_counted
  validate_no_skip_line
  validate_skip_line_fails
  epic_packet_missing_status
  crlf_manifest_and_packet
  budget_non_numeric
  decision_citation
  status_gate_pending_evidence
  status_gate_backlog_claim
  status_gate_roadmap_claim
  status_gate_pending_spellings
  status_gate_backlog_spellings
  status_gate_roadmap_spellings
  backlog_budget_and_archive
  deviation_scan_main_workpad_base
  deviation_scan_untracked_markers
  deviation_scan_fallback_base
  deviation_scan_epic_branch
  manifest_local_only_and_missing
  manifest_skill_file_missing
  seed_list_matches_manifest
  install_fresh_and_idempotent
  install_merge_keeps_own_content
  install_update_keeps_seeds
  install_update_needs_install
  install_tilde_target
  install_drive_target
  install_gitattributes_every_mode
  install_gitattributes_merge
  install_gitattributes_symlink
  install_gitattributes_manifest
  install_survives_windows_commit
  harness_check_hook_exec_bit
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
  harness_check_packet_rules
  story_worktree_start
  story_worktree_start_epic
  story_worktree_start_errors
  story_worktree_remove
  story_worktree_scan_parallel
  story_worktree_remove_hidden_work
  story_worktree_landed_is_remote
  story_worktree_resume
  story_worktree_packet_lookup
)

if [ -n "${TESTS_ONLY:-}" ]; then
  read -r -a CASES <<< "$TESTS_ONLY"
  for c in "${CASES[@]}"; do
    declare -F "case_$c" >/dev/null || { printf 'Error: unknown case %s\n' "$c" >&2; exit 2; }
  done
else
  CASES=("${ALL_CASES[@]}")
fi
if [ "${#CASES[@]}" -eq 0 ]; then
  printf 'Error: TESTS_ONLY selects no case, so nothing would be checked\n' >&2
  exit 2
fi
JOBS="${TESTS_JOBS:-8}"
case "$JOBS" in ''|*[!0-9]*|0) printf 'Error: TESTS_JOBS must be a positive whole number\n' >&2; exit 2 ;; esac

start_case() {  # $1 = case name; runs it in the background, recording rc
  local c="$1"
  {
    set +e
    (
      set -e
      CASE_MSG="$WORK/$c.msg"
      trap 'printf "line %s: %s
" "$LINENO" "$BASH_COMMAND" > "$CASE_MSG"' ERR
      "case_$c"
    ) > "$WORK/$c.log" 2>&1
    echo $? > "$WORK/$c.rc"
  } &
}

running=0
for c in "${CASES[@]}"; do
  if [ "$running" -ge "$JOBS" ]; then
    wait -n || true
    running=$((running - 1))
  fi
  start_case "$c"
  running=$((running + 1))
done
wait || true

failed=0
for c in "${CASES[@]}"; do
  if [ "$(cat "$WORK/$c.rc" 2>/dev/null || echo 1)" = "0" ]; then
    printf 'ok: %s\n' "$c"
  else
    failed=$((failed + 1))
    if [ -s "$WORK/$c.msg" ]; then
      printf 'FAIL: %s: %s\n' "$c" "$(cat "$WORK/$c.msg")"
    else
      printf 'FAIL: %s: exited without an expectation message; log tail: %s\n' "$c" "$(tail -n 3 "$WORK/$c.log" | tr '\n' ' ')"
    fi
  fi
done

printf '\n'
if [ "$failed" -gt 0 ]; then
  printf 'tests/run.sh: %d of %d case(s) failed.\n' "$failed" "${#CASES[@]}"
  exit 1
fi
printf 'tests/run.sh: all %d case(s) passed.\n' "${#CASES[@]}"
