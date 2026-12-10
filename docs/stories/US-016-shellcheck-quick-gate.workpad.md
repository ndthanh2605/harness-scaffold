# US-016 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-016.md. -->

**Environment:** `win10-gitbash:F:/Projects/harness-scaffold@4407b46`

## Plan

- [x] 1. Fix the baseline findings (TDD order: lint fails first, then fixes)
  - [x] 1.1 SC2337 here-strings / process substitution (commit-lint, harness-check, new-story, validate, deviation-scan.example, tests/run.sh)
  - [x] 1.2 SC2154 trap rewrite (.harness/quick + 6 `.example`)
  - [x] 1.3 SC2295, SC2088 (install-harness), SC2164 (harness-check, validate)
  - [x] 1.4 SC2086 arrays, SC2016 string rewrites (tests/run.sh)
- [x] 2. Add the lint step to `.harness/quick` (missing tool → `skip:` line)
- [x] 3. Proofs: AC3 clean lint, AC4 quick green, AC5 mutation, AC2 hidden tool, AC6 diff, AC7 fresh install
- [x] 4. Docs: TEST_MATRIX row, backlog status, ROADMAP tick + "Last updated"
- [x] 5. harness-supervise (fresh agent), then human_review

## Acceptance Criteria

- [x] AC1 lint runs before tests; finding → non-zero with fix message
- [x] AC2 missing tool → `skip: shellcheck not installed` line, suite still runs
- [x] AC3 0 findings, no disable directive
- [x] AC4 quick green, 23 cases
- [x] AC5 injected `$1` → quick FAIL
- [x] AC6 secret-scan.sh unchanged
- [x] AC7 fresh install green

## Validation

- [x] `shellcheck -f gcc scripts/*.sh .harness/*.example .harness/quick tests/run.sh`
  — rc 0, no output (AC3). `grep -rn 'shellcheck disable' scripts .harness tests`
  — no hit; no `.shellcheckrc` (AC3).
- [x] Red first: with only the new lint step in `.harness/quick` and the
  baseline code, `bash scripts/validate.sh quick` → rc 1, ends with
  `quick: FAIL — shellcheck reported the issues above; fix the code ...` (AC1).
- [x] `bash scripts/validate.sh quick` after the fixes → rc 0,
  `ok: shellcheck: shell gates clean`, `tests/run.sh: all 23 case(s) passed.` (AC1, AC4)
- [x] Mutation: copy of `git ls-files -co --exclude-standard`, `git init`,
  append `echo $1` to `.harness/e2e.example`, run quick → rc 1,
  `In .harness/e2e.example line 18: ... SC2086`, then the FAIL line (AC5).
- [x] shellcheck not on `PATH` → quick rc 0, line 5 of output is
  `skip: shellcheck not installed (install it to lint shell gates)`, then
  harness-check and 23/23 cases (AC2).
- [x] `git diff --quiet 4407b46 -- scripts/secret-scan.sh` → rc 0 (AC6).
- [x] Fresh `install-harness.sh --directory <tmp> --yes` → rc 0; 7 of
  the 10 changed shipped files compared byte-identical in the target
  (supervise compared all 10); `.harness/quick` not
  shipped; `harness-check.sh` green there (AC7).

## Proof Notes (beyond the ACs)

- Rewritten test strings are byte-identical to HEAD (scratch `eqcheck.sh`
  evaluates the old and new bash expressions and compares): the US-902
  fixture (108 bytes, `cmp`), the push-skill grep string, and the
  copied-pattern regex in `case_skills_call_scripts`. The regex is a
  must-not-match check, so a wrong rewrite would have passed vacuously.
- Rewritten ERR trap: `set -euo pipefail` + the new e2e trap + `(exit 7)`
  prints `e2e: FAIL — line 2 exited 7 ...`, script rc 7: `$?` inside the
  trap's `echo` is still the failing status.
- SC2295 was a real (log-only) bug. `--override` into a target dir named
  `t[1]`: the old installer logs the absolute backup path (the `[1]` glob
  does not match itself), the new one logs `.harness-backup/<ts>/docs/HARNESS.md`.
  No `tests/run.sh` case covers the `--override` backup log line.
- Not testable deterministically: the SC2337 SIGPIPE race. Its proof is
  the clean lint plus the green suite; no case reproduces the race.

## Baseline

shellcheck 0.12.0 at `4407b46`, default severity, AC1 scope: 37 findings,
0 errors.

| File | Codes (count) |
| --- | --- |
| `scripts/commit-lint.sh` | SC2337 ×2 (l.35, 47) |
| `scripts/harness-check.sh` | SC2164 (l.16), SC2337 ×4 (l.62, 134, 141, 144) |
| `scripts/install-harness.sh` | SC2088 (l.71), SC2295 ×3 (l.119, 225, 237) |
| `scripts/new-story.sh` | SC2337 ×2 (l.32, 33) |
| `scripts/validate.sh` | SC2164 (l.30), SC2337 (l.56) |
| `scripts/secret-scan.sh` | none |
| `.harness/deviation-scan.example` | SC2154 (l.27), SC2337 (l.137) |
| `.harness/{e2e,integration,platform,quick,release}.example` | SC2154 ×1 each (l.9) |
| `.harness/quick` | SC2154 (l.7) |
| `tests/run.sh` | SC2337 ×3 (l.79, 82, 259), SC2086 ×8 (l.239, 248, 256, 365, 373), SC2016 ×3 (l.123, 474, 476) |

## Deviations

None.

## Notes

- 2026-12-10: Synced main with origin/main. Result: clean. HEAD: 4407b46
- 2026-12-10: todo → in_progress. shellcheck 0.12.0 installed via winget
  (human approved). This session's PATH predates the install; commands
  prepend the winget package dir.
- 2026-12-10: SC2088 fix first came out as a bare `~/*)` (a sed escape was
  lost). A bare `~` in a case pattern tilde-expands, so the branch would
  never match; caught on read-back and fixed with the Edit tool to `\~/*)`.
- 2026-12-10: Found, not fixed (out of scope, no invariant crossed):
  `expand_path`'s `${1#~/}` never strips a literal `~/` (`HOME=/h`,
  `expand_path "~/foo"` → `/h/~/foo`). Backlog: "Installer Mangles a Quoted
  `~/` Directory". Also backlog: "Story Template Still Describes the PR
  Gate" (this packet was scaffolded with the PR-era comment).

- 2026-12-10: harness-supervise (fresh agent) on `4407b46..bbf898d`: all
  L0–L2 checks verified, "Needs your decision" none. Fixed its 4 doc
  inaccuracies (SC2337 is 13; 10 shipped files changed; `cd || exit 1`
  changes the unreachable failed-`cd` path in the two no-`-e` scripts).
  Filed "Installer Rejects a Windows Drive Path" (pre-existing).
- 2026-12-10: in_progress → human_review.
- 2026-12-10: human approved in chat ("duyệt"); status human_review → done.

## Confusions
