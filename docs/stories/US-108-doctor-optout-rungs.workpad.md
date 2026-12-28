# US-108 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-108-doctor-optout-rungs.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-108@357bd75`

## Plan

- [x] 1. Packet and workpad (`new-story.sh`), status `in_progress`.
- [x] 2. Case `doctor_reports_optout_rungs` in `tests/run.sh`, registered in `ALL_CASES`; red against the unchanged doctor.
- [x] 3. `harness-doctor.sh`: read each existing rung hook and print an `opt-out:` line when its only command echoes or printfs a `skip` line; header, usage and `scripts/README.md` entry.
- [x] 4. Gardener Step 2.5 item 5 reads the doctor's `opt-out:` lines instead of its own grep.
- [x] 5. Ledger row `skip-rung-grep-noise` to `promoted-L1`; `docs/TEST_MATRIX.md` row.
- [x] 6. Targeted cases green, shellcheck clean.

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

- 2026-12-28: Red before (case run against the unchanged doctor at 357bd75):
  `FAIL: doctor_reports_optout_rungs: harness-doctor.sh (an echo opt-out): expected output containing 'opt-out: rung 'e2e' (.harness/e2e): no browser UI', got: note: managed files were not compared with the harness — rerun with --source <a full git clone of the harness> to check them harness-doctor: no problems found.`
- 2026-12-28: Green: `TESTS_ONLY="doctor_reports_optout_rungs doctor_clean_install doctor_lists_problems doctor_optin_by_structure doctor_cannot_run doctor_drift_from_source doctor_in_terminal doctor_drift_cannot_run" bash tests/run.sh` → 7 passed, 1 not applicable here (`doctor_in_terminal`: no util-linux `script` on Git Bash). `shellcheck scripts/harness-doctor.sh tests/run.sh` (0.12.0) clean. The doctor on this repository prints no `opt-out:` line (`.harness/quick` has real commands) and exits 0.
- 2026-12-28: Decided by the implementer: an opt-out is information, not a problem. It prints an `opt-out:` line (its own prefix, so the gardener can take it without parsing `note:` lines) and leaves the exit code alone, because an opted-out rung is a legitimate project choice and exit 1 would make the doctor red on a healthy install.
- 2026-12-28: Decided by the implementer: the doctor reads the hook's text and never runs it (it is read-only, and a hook can be slow or have side effects). The opt-out shape: after dropping blank lines, comments (the shebang among them), `set ...`, `trap ...`, and a bare `exit` or `exit 0`, exactly one line is left and it is `echo` or `printf` of `skip` or `skip:<reason>` (quotes and a trailing `\n` dropped). This matches what `.harness/README.md` and the `.example` headers tell a project to write, including a hook that keeps the example's `set`/`trap` lines. A hook that echoes skip through a variable or a heredoc is not reported; validate.sh still honours it at run time.
- 2026-12-28: Decided by the implementer: only the five rung names are read (`quick integration e2e platform release`, the list the doctor already checks), so an `.example` file or a missing hook never yields a line.
- 2026-12-28: Decided by the implementer: the test case is placed after the other doctor cases in `tests/run.sh` and appended at the end of `ALL_CASES`.

## Supervise fix

An independent supervise after the landing (027b2e0) ran 24 hook shapes through
the doctor and `validate.sh e2e` and found them disagreeing: D1 false opt-outs
(the awk took the whole rest of the line, so `echo "skip: no ui"; exit 3` and
`echo "skip: x" >/dev/null` read as opt-outs), D2 reasons carrying shell text,
D3 shapes `validate.sh` honours that the doctor missed.

- 2026-12-28: Rebased onto main (fast-forward to 83042e1, which contains 027b2e0).
- 2026-12-28: New case `doctor_optout_matches_validate`: a 27-row table; each row
  writes `.harness/e2e`, runs the doctor and `validate.sh e2e`, and requires the
  same verdict (opt-out with the same reason, or none). Rows marked `miss:` are
  shapes the doctor leaves out on purpose (heredoc, pipe, variable): it must be
  silent there while `validate.sh` opts out.
- 2026-12-28: Red before, against the doctor at 83042e1 (18 rows wrong; the
  `validate.sh` column matched every expectation):
  - `FAIL: doctor_optout_matches_validate: hook [echo "skip: no ui"; exit 3]: expected '-' from both, got doctor 'no ui; exit 3', validate.sh '-'`
  - `hook [echo "skip: x" >/dev/null]: expected '-' from both, got doctor 'x >/dev/null', validate.sh '-'`
  - `hook [echo "skip: x"; exit 0]: expected 'x' from both, got doctor 'x; exit 0', validate.sh 'x'`
  - `hook [echo "skip: x" && exit 0]: expected 'x' from both, got doctor 'x && exit 0', validate.sh 'x'`
  - `hook [echo "skip: x"  # opted out]: expected 'x' from both, got doctor 'x  # opted out', validate.sh 'x'`
  - `hook [echo "skip: x" >&2]: expected 'x' from both, got doctor 'x >&2', validate.sh 'x'`
  - `hook [printf 'skip: %s\n' "no ui"]: expected 'no ui' from both, got doctor '%s\n no ui', validate.sh 'no ui'`
  - `hook [echo 'skip: it'\''s']: expected 'it's' from both, got doctor 'it\s', validate.sh 'it's'`
  - `hook [exec echo "skip: x"]: expected 'x' from both, got doctor '-', validate.sh 'x'`
  - `hook [printf '%s\n' "skip: x"]: expected 'x' from both, got doctor '-', validate.sh 'x'`
  - `hook [echo "skip: x" \n exit 0  # opted out]: expected 'x' from both, got doctor '-', validate.sh 'x'`
  - `hook [echo -n "skip: x"]: expected 'x' from both, got doctor '-', validate.sh 'x'`
  - `hook [: \n echo "skip: x"]: expected 'x' from both, got doctor '-', validate.sh 'x'`
  - `hook [echo "  skip: x"]: expected 'x' from both, got doctor '-', validate.sh 'x'`
  - `hook [set -x \n echo "skip: x"]: expected '-' from both, got doctor 'x', validate.sh '-'`
  - `hook [trap 'echo bye' EXIT \n echo "skip: x"]: expected '-' from both, got doctor 'x', validate.sh '-'`
  - `hook [exit 0 \n echo "skip: x"]: expected '-' from both, got doctor 'x', validate.sh '-'`
  - `hook [echo "skip: x" | cat]: expected the doctor silent and validate.sh 'x', got doctor 'x | cat', validate.sh 'x'`
- 2026-12-28: Fix: `optout_reason` in `scripts/harness-doctor.sh` parses the one
  command line into words (single and double quotes, backslash escapes; any
  `$`, backtick or glob character means "not reported"), accepts only a
  trailing `>&2`/`1>&2`/`2>&1`, `; exit [0]`, `&& exit [0]`, `;` and a comment,
  computes what `echo` (`-n` allowed) or `printf` (escapes `\n`, `\t`, `\\`;
  conversions `%s` and `%%` only, one argument per `%s`) prints, and then reads
  that output the way `validate.sh` does (leading blanks dropped, one non-blank
  line, `skip` or `skip:`). Non-command lines: blank, comments, `:`, `set`
  without a trace option (`-x`/`-v`/`xtrace`/`verbose`), `trap ... ERR`, and
  `exit`/`exit 0` with an optional comment; any command after such an `exit`
  means "not reported". A hook that is not executable or has CRLF line endings
  gets no opt-out line (it already has a problem line, and `validate.sh` would
  not run it on Linux).
- 2026-12-28: Decided by the implementer: the table is a new case next to
  `doctor_reports_optout_rungs` (kept: it covers `.harness/quick`, a missing
  hook and the `.example` files on one doctor run), not a rewrite of it.
- 2026-12-28: Decided by the implementer: where a shape is ambiguous the doctor
  stays silent (heredoc, pipe, variable, `printf` with another conversion,
  `echo -e`, a backslash in an `echo` word, which `sh` echo may expand);
  `scripts/README.md` says which shape it reads and that other shapes get no line.
- 2026-12-28: Decided by the implementer: the row with real commands uses an
  unset setting (`NO_SUCH_SETTING`) rather than `command -v make`, as the
  latter's verdict depends on the machine (Git Bash has no `make`, so
  `validate.sh` read it as an opt-out).
- 2026-12-28: Green at b8bb2a5 on Git Bash (gawk): the 9 doctor cases, 8 passed, 1 not applicable; `TESTS_TRACE=1` over them leaves no untraced message of the opt-out code (the one doctor line left, `could not list the story packets`, is printed by a case outside the doctor group). On Debian WSL (mawk 1.3.4), a clone of the branch at b8bb2a5: `doctor_optout_matches_validate` and `doctor_reports_optout_rungs` pass. `tests/script-conventions.sh` flagged `(;|&&)` in the awk as a bash 4 `|&`; the regex was reordered to `(&&|;)`.
- 2026-12-28: Ledger row `static-mirror-diverges-from-runtime` added (count 1,
  `promoted-L0`, pointing at the table case).

## Confusions

<!-- only include when something was genuinely unclear during execution -->
