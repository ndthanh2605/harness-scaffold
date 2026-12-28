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

## Confusions

<!-- only include when something was genuinely unclear during execution -->
