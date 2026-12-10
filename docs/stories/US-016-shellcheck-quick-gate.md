# US-016 Shellcheck Quick Gate

## Status

done

<!-- State machine: see docs/HARNESS.md → ### State Machine (stories push to
     main directly; no PR gate). -->

## Lane

normal

## Product Contract

This repository's own quick gate (`.harness/quick`) lints every shell gate
with `shellcheck` before it runs the test suite, so silent exits and unquoted
expansions are caught before review instead of at run time. Source: backlog
item "Shell Gates Are Not Linted" (`docs/HARNESS_BACKLOG.md`), ROADMAP
Phase 2b.

Human decisions on 2026-12-10:

1. Install `shellcheck` on the maintainer machine (`winget install
   koalaman.shellcheck`, 0.12.0), so the lint really runs here instead of
   only printing a skip line.
2. Lint scope includes `tests/run.sh` and `.harness/quick` as well as
   `scripts/*.sh` and `.harness/*.example`: they are gates too.
3. Fix findings by rewriting the code. No `# shellcheck disable=` directive
   is added, including for the intentional literal strings in `tests/run.sh`.

Baseline at `4407b46` (shellcheck 0.12.0, default severity): 37 findings,
0 errors, none in `scripts/secret-scan.sh`. Listed in the workpad.

## Relevant Product Docs

- `docs/HARNESS.md` — Validation Ladder (the `skip` opt-out sentinel).
- `docs/HARNESS_BACKLOG.md` — "Shell Gates Are Not Linted".
- `docs/GARDEN_LEDGER.md` — rows `silent-exit-under-pipefail`,
  `platform-masked-defect`.
- `docs/stories/US-013-harness-script-tests/` — `tests/run.sh` and AC7 (no
  case may be dropped or narrowed).

## Acceptance Criteria

- AC1: `.harness/quick` runs `shellcheck` over `scripts/*.sh`,
  `.harness/*.example`, `.harness/quick` and `tests/run.sh` before
  `tests/run.sh`. Any finding makes the hook exit non-zero, and the output
  names the file, line and code and says how to fix it.
- AC2: When `shellcheck` is not on `PATH`, the hook prints a line that
  starts with `skip: shellcheck not installed` and still runs the full test
  suite; its exit code is the suite's. The hook never prints a bare `skip`
  line as its only output.
- AC3: `shellcheck` over the AC1 scope reports zero findings at default
  severity, and the scope contains no `shellcheck disable` directive.
- AC4: The fixes keep behavior: `bash scripts/validate.sh quick` is green
  with all 23 cases, and no case is removed or narrowed.
- AC5: Mutation proof. In a temp copy, an injected violation (an unquoted
  `$1` in a `.harness/*.example`) makes `bash scripts/validate.sh quick`
  fail, naming that file.
- AC6: `scripts/secret-scan.sh` is byte-identical to `4407b46`.
- AC7: A fresh `install-harness.sh --yes` into an empty temp repo installs
  the changed shipped files, and `harness-check.sh` is green there.

## Design Notes

- SC2337 (13): `printf … | grep -q` under `pipefail` races. `grep -q` exits
  at the first match, the writer can get SIGPIPE, and the pipeline returns
  141, which an `if` reads as "no match". Rewrite to a here-string,
  `grep -q … <<< "$x"`.
- SC2154 (7): `trap 'rc=$?; … $rc' ERR`. Rewrite the trap to use `$?`
  directly in the message, so no variable is needed.
- SC2295 (3): `${backup#$TARGET_DIR/}` matches `$TARGET_DIR` as a glob.
  Quote it: `${backup#"$TARGET_DIR"/}`.
- SC2164 (2): `cd "$ROOT"` → `cd "$ROOT" || exit 1`. `harness-check.sh` and
  `validate.sh` deliberately run without `set -e`, so this is a real change:
  a failed `cd` used to continue in the caller's directory and now exits 1.
  The branch is unreachable in practice (`ROOT` comes from a `cd … && pwd`
  that already succeeded), and exiting beats checking the wrong tree.
- SC2088 (1): case pattern `"~/"*)` matches a literal `~/` on purpose.
  Rewrite as `\~/*)`.
- SC2086 (8): word-split `$SECRET_PATHS`/`$CLEAN_PATHS` in `tests/run.sh`.
  Convert the lists to bash arrays.
- SC2016 (3): literal `$`/backticks inside single quotes in `tests/run.sh`.
  Rewrite the strings (for example, build them from a variable or escape
  inside double quotes) so the intent needs no directive.
- Lint message on failure: `quick: FAIL — shellcheck found issues above;
  fix the code (do not add a disable directive) and rerun`.

## Invariants & Flex

- `[INVARIANT]` `scripts/secret-scan.sh` is not touched (AC6). Any change to
  it is high-risk and goes back through intake.
- `[INVARIANT]` The missing-tool path never fails the rung and never prints
  a bare `skip` (AC2; `scripts/validate.sh` reads that as an opt-out).
- `[INVARIANT]` No `# shellcheck disable` directive and no `.shellcheckrc`
  that narrows the lint (human decision 3).
- `[INVARIANT]` No test case is dropped or narrowed (US-013 AC7).
- `[INVARIANT]` Shipped scripts keep their interface: arguments, exit codes,
  and output lines.
- `[FLEX]` How each finding is rewritten, and the exact wording of the lint
  messages.

## Declared Files

```files
.harness/quick
.harness/deviation-scan.example
.harness/e2e.example
.harness/integration.example
.harness/platform.example
.harness/quick.example
.harness/release.example
scripts/commit-lint.sh
scripts/harness-check.sh
scripts/install-harness.sh
scripts/new-story.sh
scripts/validate.sh
tests/run.sh
docs/stories/US-016-shellcheck-quick-gate.md
docs/stories/US-016-shellcheck-quick-gate.workpad.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | — |
| Integration | — |
| E2E | — |
| Platform | `shellcheck` over the AC1 scope: 0 findings (AC3); `grep -rn 'shellcheck disable'` over the scope: no hit (AC3); `bash scripts/validate.sh quick` green, 23 cases (AC1, AC4); temp copy with an injected unquoted `$1` → quick FAIL naming the file (AC5); `PATH` without shellcheck → `skip: shellcheck not installed` line, suite still runs (AC2); `git diff 4407b46 -- scripts/secret-scan.sh` empty (AC6); fresh install into an empty temp repo, `harness-check.sh` green (AC7) |
| Release | — |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- A planned interface, signature, dependency, or data model does not work as
  specified and must change.
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.
- The only way to make something pass is a workaround, `TODO`/`FIXME`/`HACK`,
  or a suppressed warning / type error.
- An architecture constraint must be bent.

## Harness Delta

- This repo's quick gate lints its shell gates (L0-style mechanical check).
- Proposed (backlog): `docs/templates/story.md` still carries the PR-era
  state-machine comment ("PR linked", "human approves PR").

## Evidence

- Validation: AC1–AC7 proofs in the workpad `## Validation`, with extra
  proofs (byte-identical test strings, trap `$?`, SC2295 on a `t[1]`
  target) under `## Proof Notes`. shellcheck 0.12.0: 0 findings over the
  scope. `bash scripts/validate.sh quick` green, 23/23.
- harness-supervise (fresh agent, 2026-12-10, range `4407b46..bbf898d`)
  reran every claim: 18/18 touched files declared, no deviations, AC1–AC7
  reproduced, case-name sets identical, here-string rewrites behave the
  same across empty / multi-line / trailing-space inputs, no L3 touch.
  "Needs your decision": none. It found 4 doc inaccuracies (SC2337 count 13
  not 15; "7" vs 10 shipped files compared; `cd || exit 1` is not "same as
  `set -e`" in two scripts without `-e`), fixed in the follow-up docs
  commit, plus one pre-existing installer issue filed to the backlog.
- Pushed: `4407b46..2771a04` to origin/main on 2026-12-10 (730d183 code,
  bbf898d docs, 2771a04 supervise evidence). No other session's commits.
- Human approved in chat on 2026-12-10.

## Workpad

Execution state lives in `docs/stories/US-016-shellcheck-quick-gate.workpad.md`.
