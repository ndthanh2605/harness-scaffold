# US-110 script-conventions.sh catches the forms it still missed

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

`tests/script-conventions.sh` (repo-local, run by the quick rung, never installed) catches the forms the US-083 backfill review found it let through, and stops flagging the two clean forms it flagged wrongly, so a shipped script cannot drift past it and a clean line cannot fail it:

- root `cd` rule: options before `--` (`cd -P -- "${0%/*}/.."`), `pushd "${0%/*}/.."`, and `cd "${BASH_SOURCE[0]%/*}/.."` count as a bare `cd` into the script's folder; `CDPATH='' cd` and `CDPATH='' pushd` pass.
- bash 3.2 rule: `[ ! -v x ]`, `[[ -n a && -v b ]]` (`!`, `&&`, `||`, `-a`, `-o` before `-v`), `read -t 0.5` (fractional timeout), `{01..10}` (zero-padded range) and `${x:0:-1}` (negative length) are bash 4 syntax.
- the `read` rules ignore quoted strings and a trailing comment: `read -r line # see -i` and `echo "read -r then -i flag"` pass.

The conventions themselves (`scripts/README.md`) do not change.

## Relevant Product Docs

- `scripts/README.md` (the shell conventions the checker enforces; unchanged)
- `docs/HARNESS_BACKLOG.md` item "script-conventions.sh Still Misses Some Forms" (closed by this story)

## Acceptance Criteria

- AC1: each of `cd -P -- "${0%/*}/.."`, `pushd "${0%/*}/.."`, `cd "${BASH_SOURCE[0]%/*}/.."` is reported as a bare cd into the folder of `$0`; the same lines after `CDPATH='' ` pass.
- AC2: in a file that claims bash 3.2, `[ ! -v x ]`, `[[ -n a && -v b ]]`, `read -t 0.5`, `{01..10}` and `${x:0:-1}` are each reported; `read -t 5`, `{1..10}`, `${x: -1}`, `${x:0:1}` and `${x:-x}` pass.
- AC3: `read -r line # see -i` and `echo "read -r then -i flag"` pass.
- AC4: one fixture line per form in `case_script_conventions_more`, red against the unchanged checker, green after; `script_conventions` and `script_conventions_comments` still pass.
- AC5: `bash tests/script-conventions.sh` on the real tree is clean (no shipped script newly fails).

## Design Notes

- Domain rules: quoted strings are emptied and a trailing comment (a `#` at the start or after a blank, outside quotes) is cut by a small bash function with no process; it is applied only to the `read` rules, since other rules (e.g. `printf %(...)T`) must see quoted text.

## Invariants & Flex

- `[INVARIANT]` The checker's output contract (`<file>:<line>: <what> — <fix>`, exit 0/1/2) and the conventions in `scripts/README.md`.
- `[INVARIANT]` Only the checker and its test change; no shipped script changes unless it is a trivial, clear violation.
- `[FLEX]` The exact regexes, labels and the stripping helper.

## Declared Files

```files
tests/script-conventions.sh
tests/run.sh
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/TEST_MATRIX.md
docs/stories/US-110-script-conventions-forms.md
docs/stories/US-110-script-conventions-forms.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | `TESTS_ONLY="script_conventions script_conventions_more script_conventions_comments" bash tests/run.sh`; red before the change |
| E2E | `bash tests/script-conventions.sh` on the real tree: clean |
| Platform | shellcheck on `tests/script-conventions.sh` and `tests/run.sh` |
| Release | n/a |
| Model/Property | n/a |

## Stop Conditions

Extra stop conditions: none. (The usual ones are in `docs/HARNESS.md` →
`### Plan Deviation Protocol`.)

## Harness Delta

The L1 convention check (`tests/script-conventions.sh`) covers more forms; backlog item "script-conventions.sh Still Misses Some Forms" closed.

## Evidence

- Red before (bbd491c's fixtures on the unchanged checker): 13 findings instead of 19; 8 forms missed (`[ ! -v`, `&& -v`, `read -t 0.5`, `{01..10}`, `${x:0:-1}`, `cd -P --`, `pushd`, `BASH_SOURCE`), 2 clean lines flagged (`read -r line # see -i`, `echo "read -r then -i flag"`); see the workpad.
- Green on bbd491c: `TESTS_ONLY="script_conventions script_conventions_more script_conventions_comments" bash tests/run.sh` 3 of 3 passed (Git Bash); `bash tests/script-conventions.sh` on the tree: ok, 18 files, 10 claim bash 3.2; shellcheck clean on `tests/script-conventions.sh` and `tests/run.sh`.
- Supervise fix (D4, D5): `strip_code` rewritten as a quote- and `${`-aware scanner; red before on the 4 new must-flag lines (fx32b.sh:25-28 missed) and the must-pass line (fx32b.sh:29 flagged), then the three targeted cases passed, `TESTS_TRACE=1` showed no untraced `tests/script-conventions.sh` message, shellcheck clean, the real tree still clean. Ledger row `prefilter-hides-true-positives` (promoted-L0). See the workpad `## Supervise fix`.
- Not run (per the orchestrator's speed mode): the full suite, `validate.sh`, `wsl-gate.sh`; not pushed.
- Pushed: 357bd75..027b2e0 and, after the supervise fix, 83042e1..5644693 to origin/main on 2026-12-28 (83042e1 is another session's workpad-template commit). Final gate on 5644693: Git Bash quick 207 passed, 5 n/a, shellcheck clean; WSL quick 200 passed, 12 n/a; Linux CI run 52208346486 green (210 passed, 2 n/a).

