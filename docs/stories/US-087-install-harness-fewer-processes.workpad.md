# US-087 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-087-install-harness-fewer-processes.md. -->

**Environment:** `windows:F:/Projects/harness-scaffold.worktrees/US-087@5a35a2c` (tests in WSL Debian, bash 5.2.37, mawk)

## Plan

- [x] 1 Baseline: strace the full suite in WSL, count the processes install-harness.sh creates
- [x] 2 Cut the sites the profile names (`source_git`, path helpers, `was_shipped`, `merge_claude_md`, compares, `$( )` without `exec`)
- [x] 3 Add a case for the old-process fallbacks no case reached
- [x] 4 Full suite in WSL, targeted Git Bash cases, shellcheck, conventions, harness-check
- [x] 5 Measure again with the same method

## Acceptance Criteria

- [x] AC1 no `( unset …; git )` subshell; GIT_* unset once in `load_history`; one `rev-parse` for both probes
- [x] AC2 path helpers set REPLY; the folder is entered back (`enter_physical`/`leave_dir`)
- [x] AC3 bash-read compares and hash input; NUL / no-final-newline fall back to the old processes
- [x] AC4 one awk in `merge_claude_md`; NUL target writes a merged file as before; created CLAUDE.md mode kept
- [x] AC5 `exec` in single-command `$( )`; `backup_file`/`find_python` set REPLY; lazy backup `date`; `report_update` without grep/sed
- [x] AC6 creations by install-harness.sh, full WSL suite: 4,775 → 1,662 (−65%), see Notes
- [x] AC7 full suite green in WSL; new case green on old and new script, red with each fallback off

## Validation

- [x] `bash tests/run.sh` (WSL, new script + new case) — 165 passed, 12 n/a (tree-sitter, junctions)
- [x] `TESTS_ONLY=install_update_byte_fallbacks bash tests/run.sh` (WSL) against the old script — passes (behaviour unchanged)
- [x] mutation runs (WSL): was_shipped fallback off, same_ignoring_cr fallback off, NUL CLAUDE.md file path off, .gitattributes fallback off — each makes the new case fail
- [x] Git Bash `TESTS_ONLY="install_drive_target install_update_current_claude_block install_update_byte_fallbacks install_survives_windows_commit install_tilde_target"` — 5 passed
- [x] shellcheck 0.12.0 on `scripts/install-harness.sh tests/run.sh` — clean
- [x] `bash tests/script-conventions.sh` — ok (bash 3.2 rule included)
- [x] `bash scripts/harness-check.sh` — ok

## Deviations

None.

## Notes

- 2026-12-26: Measurement (WSL, `strace -f -e trace=execve,clone,clone3,fork,vfork`
  over `bash tests/run.sh`; a counter attributes each non-thread clone to the
  process that made it, where a fork of an install-harness.sh bash counts for the
  installer until it execs something else). 145 installer launches both times.
  Before (5a35a2c): 4,775 creations; after: 1,662 (−3,113, −65%, 11.5 per launch
  instead of 32.9). Execs left: awk 306, git 275, cp 212, curl 162 (remote-source
  cases), python3 158, mkdir 131, tar 74, sort 67, date 32. Gone: tr 324, cmp 268,
  grep 247; mktemp 153 → 10, rm 135 → 9, date 135 → 32. Same tree (15c6c5e,
  US-090's suite), old against new script: installer 4,778 → 1,662, whole suite
  18,937 → 15,806 creations (−3,131, −16.5%). After the rebase onto 77d552a: full
  WSL suite 166 passed, 12 n/a.
- Decisions, made by the orchestrator's delegate:
  - GIT_* are unset in `load_history` instead of per call. Only `--update` with a
    local source reads the history, and no git before it needs them; the one git
    after it outside the source (`load_same_as_source`'s hash-object of absolute
    files) gives the same answer or falls back to `cmp` as before; no other
    program the installer starts reads them.
  - `was_shipped` is not batched into one `hash-object --stdin-paths`: that hashes
    files as they are, and the old code hashes the text with every CR removed. A
    bash read plus one `hash-object --stdin` per file is exact and costs one
    process (was six).
  - Copies are not batched: `cp -p` writes through an existing target and `tar`
    replaces it, which changes a linked or hard-linked target. New files already
    go in one tar (US-063).
  - The backup folder's timestamp is taken at the first backup, not at start: the
    name is a run time either way, and most runs back up nothing.
  - A created CLAUDE.md keeps mode 0600 minus umask, the mode the old `cp` from a
    `mktemp` file gave it (a subshell with `umask u-x,go-rwx`). That mode looks
    unintended (other files get 0644); changing it is a behaviour change left for
    the human (HARNESS_BACKLOG candidate, not filed here).
  - Accepted edges where text differs only on a failure no real run reaches: an
    unreadable or directory CLAUDE.md no longer prints grep's error line before
    the append path; a source CLAUDE.md with a NUL byte (the harness's own file)
    would lose the byte; the cd back after a lookup sets PWD when the starting
    folder was deleted.
- Untouched on purpose: `retired_files` in `$( )`, the `.gitattributes` write path
  (head/tail keep the project's bytes), the interactive `read_tty`.
- Close-out 2026-12-26, decided by the orchestrator: status `done`. orchestrator's Git Bash `validate.sh quick` on eb0bd18 (2026-12-26), after all four Phase 19 stories landed: exit 0, 269 s wall (394 s before Phase 19, -32%), 175 passed / 4 n/a, System handles +21,376.
