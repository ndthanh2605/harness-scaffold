# US-110 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-110-script-conventions-forms.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/US-110@357bd75`

## Plan

- [x] Fixtures for each form in `case_script_conventions_more` (red against the unchanged checker)
- [x] Checker: cd/pushd/BASH_SOURCE, `-v` after `!`/`&&`/`||`, three new bash 4 forms, strip strings/comments for the `read` rules
- [x] Green: targeted cases, real tree, shellcheck
- [x] Close the backlog item (archive + index), TEST_MATRIX row

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

None.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-28: Lane: normal (repo-local checker; nothing ships). Human-approved story run by an orchestrator; open choices decided by the implementer.
- 2026-12-28: Red before (fixtures added, checker unchanged): 13 findings instead of 19. Missed: fx32b.sh:15 `[ ! -v here ]`, :16 `[[ -n a && -v here ]]`, :17 `read -t 0.5`, :18 `{01..10}`, :19 `${here:0:-1}`; fx4b.sh:5 `cd -P --`, :6 `pushd`, :7 `cd "${BASH_SOURCE[0]%/*}/.."`. Flagged wrongly: fx32b.sh:20 `read -r line # see -i`, :21 `echo "read -r then -i flag"`. (A first draft of line 20 had `< /dev/null` before the comment, which the old rule already stopped at, so it did not reproduce; changed to the backlog's exact form.)
- 2026-12-28: Green: `TESTS_ONLY="script_conventions script_conventions_more script_conventions_comments" bash tests/run.sh` 3 of 3 passed; `bash tests/script-conventions.sh` on the tree: ok (18 files, 10 claim bash 3.2), no shipped script newly fails, none changed; shellcheck clean on both files.
- 2026-12-28: Hand probes, all as expected: pass `[ -n "$x" ] && grep -v y`, `test -n x || grep -v y`, `read -r a b <<< "$x" # n=${#a} -i`, `{0..9}`, `${x:1:$n}`, `${x:-a}:-b`, `read -r -t 10`, `echo 'read -i' "read -N" # read -i`; flag `read -ri x`, `[[ a || ! -v b ]]`, `read -rt0.5 x`, `${a[1]:2:-3}`.
- 2026-12-28: Decided by the implementer: (1) string/comment stripping applies only to the two `read` rules (other rules such as `printf %(...)T` must see quoted text); a backslash-escaped quote is not handled (cheap form, per the backlog's "where cheap"). (2) `-a`/`-o` count like `&&`/`||` before `-v` (the `[ ]` forms). (3) `CDPATH='' pushd` is masked like `CDPATH='' cd`; the fix message still names `cd`. (4) `{1..10..2}` (a bash 4 step) is not added: the backlog names three forms; left open below.
- Open: `{a..b..step}` brace increments are also bash 4 and not checked; `[^]]*` in the `-v` rule stops at the first `]`, so `[[ -n "${a[0]}" && -v b ]]` is missed. Neither appears in a shipped script.

## Supervise fix

- 2026-12-28: Independent supervise (after 027b2e0 landed) found D4: `strip_code` hid real violations the 357bd75 checker caught, and D5: a false positive from the same cause. Fixtures added to `case_script_conventions_more`: fx32b.sh:25 `x=${line%% #*}; read -i v w`, :26 `case $c in \"*) read -N 1 k ;; esac`, :27 `[[ $x == *\'* ]] && read -i a b`, :28 `y=$'it\'s'; read -N 1 m` (must flag), :29 `echo "a \" read -i x"` (must pass).
- Red before (the checker at 83042e1): 20 findings instead of 23; lines 25-28 missed, line 29 flagged.
- Fix: `strip_code` is now a per-character scanner. Outside quotes `\X` is kept as a pair; inside `"..."` and `$'...'` a backslash escapes the next character; a `#` starts a comment only at the start or after a blank and with no open `${`; an unclosed quote keeps the rest of the line (fails toward checking).
- Green: `TESTS_ONLY="script_conventions script_conventions_more script_conventions_comments" bash tests/run.sh` 3 of 3 passed; `TESTS_TRACE=1` once: no message of `tests/script-conventions.sh` untraced (the other trace problems are files outside this subset); shellcheck clean (two SC1003 infos on `'\'` fixed by writing `"\\"`); `bash tests/script-conventions.sh` on the tree: ok. Earlier hand probes still behave; added: `echo "${x:-"a # b"}" # -i` and `read -r q # "unclosed -i` pass.
- Decided by the implementer: a backslash inside single quotes (not `$'`) is literal, as in bash; `${` depth counts only `${`, not a bare `{`.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
