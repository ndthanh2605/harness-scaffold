# US-089 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-089-harness-check-fewer-processes.md. -->

**Environment:** `windows:F:/Projects/harness-scaffold.worktrees/US-089@5a35a2c`; verification in WSL Debian (`~/w89`, bash 5.2.37, mawk 1.3.4 and gawk 5.2.1)

## Plan

- [x] 1 `harness-check.sh`: one awk for packets and docs; glob for the skill files; CLAUDE.md in the citation greps; `exec` in git `$( )`; evidence section without `ev_git`/`sed` pipelines
- [x] 2 `validate.sh`: `run_hook` and `passed` with parameter expansion; grep for skipped lines only when one may be there; `exec bash harness-check.sh`; rung check without grep for a listed rung
- [x] 3 deviation scan: one `--name-status` diff for both checks, one sort+grep filter, one awk for Declared Files, `exec` in `$( )`, glob for `STORY_DIR`; `deviations.sh` execs its awk
- [x] 4 new case `deviation_scan_index_and_base` (paths with no case before)
- [x] 5 WSL: full suite, old-vs-new comparisons, strace counts

## Acceptance Criteria

- [x] AC1 harness-check: one awk, glob, 5 greps to 3, `cite_unrun` kept (`case_citation_unreadable_file` green)
- [x] AC2 validate.sh `run_hook` without tr/grep/sed for the opt-out
- [x] AC3 deviation scan: one name-status diff, one filter pipeline, one awk; deviations.sh exec
- [x] AC4 process count drop in WSL: −2,300 creations (−12.9%) for the scripts (table below); the Git Bash wall time is the orchestrator's final measurement
- [x] AC5 full suite green in WSL; old-vs-new comparison; differences listed below

## Validation

- [x] `bash tests/run.sh` in WSL (`~/w89`): 164 passed, 12 not applicable before the new case; 165 passed, 12 not applicable with it (inside the counted `validate.sh quick`, exit 0)
- [x] `TESTS_ONLY="deviation_scan_index_and_base" bash tests/run.sh` with the old scan (main 5a35a2c + this `tests/run.sh`): passed; with the new scan (and two other scan cases): passed
- [x] Old-vs-new harness-check on 26 fixtures (scratchpad `u89eq.sh`, under mawk and under gawk): skill trees with dotfiles, a depth-1 file, linked folders and files, a linked `.claude/skills`, mixed-case and hyphen names for sort order; HARNESS.md with duplicate and unsorted decision refs; backlog and ROADMAP claims (empty title, emphasis, continuation lines, fenced blocks); CRLF docs; empty and missing docs; no installer; CLAUDE.md budget and two blocks; seeds; no git; an untracked script; each doc unreadable; CLAUDE.md and a shipped source both unreadable; a budget override. Byte-identical except the differences in Notes.
- [x] Old-vs-new `validate.sh` on 22 hook outputs x 4 exit codes and 9 rung names (scratchpad `u89val.sh`): identical except invalid UTF-8 (Notes)
- [x] Old-vs-new deviation scan on 17 repos (scratchpad `u89dev.sh`, mawk and gawk): main and story branches, epics, `STORY_DIR` (folder, symlink, symlink with `/`), `DEVIATION_BASE=HEAD`/bogus, `DEVIATION_MAIN` good/bad, no workpad SHA, two and no in_progress stories, staged-only and staged-then-deleted new files, a marker reverted in the work tree, a rename, excluded and non-source paths, a path with spaces, an unreadable untracked file, a CRLF packet: identical except `$LINENO` in the ERR-trap message
- [x] Git Bash: `shellcheck` 0.12.0 on the four scripts clean; `bash tests/script-conventions.sh` ok; `bash scripts/harness-check.sh` passes (87 packets)
- [x] strace counts of `bash scripts/validate.sh quick` in WSL (`strace -f -e trace=execve,clone,clone3,fork,vfork`; creations = clone/fork returning a pid, threads left out; scratchpad `u89count.sh`):

  | Tree | Process creations | Successful execs | Suite |
  | --- | ---: | ---: | --- |
  | main 5a35a2c | 17,871 | 11,833 | 164 passed, 12 n/a |
  | main + the four scripts of this story | 15,571 (−2,300, −12.9%) | 10,742 (−1,091) | 164 passed, 12 n/a |
  | this branch (scripts + new case) | 15,773 (−2,098) | 10,859 (−974) | 165 passed, 12 n/a |

  Execs by program, main vs scripts only: awk 1,153 → 664, grep 1,214 → 811, sort 411 → 263, tr 402 → 367; the rest of the saving is forks that never exec (`$( )` with a redirect, functions in `$( )`, pipelines). Counts move by about ±50 per program between runs (the suite's parallel scheduling).

## Deviations

None.

## Notes

- 2026-12-26: decided by the orchestrator's delegate (no question to the human):
  - The scan keeps two diffs for check 1 (`BASE..HEAD` as `--name-status`, and `HEAD` against the work tree). One `git diff BASE` alone would drop a file changed in the commits and put back to the base in the work tree, whose committed markers the scan reports today; the new case pins that. The index-only list (`git diff --cached --name-only`) is dropped from check 1: such a path has no added line in either diff check 1 reads, so it never printed anything. Check 2 keeps `--cached --diff-filter=A` (a staged new file deleted from the work tree is still reported).
  - Hook output is still captured with `$("$hook" 2>&1)`, without `exec`: on Git Bash `exec` of an empty hook file exits 126 where the plain run exits 0, and a bad interpreter or a binary gets other messages.
  - Hook links keep one `cat-file blob` per link (now with `exec`), not `cat-file --batch`: a link is rare and a chain needs each answer before the next query.
  - Paths are still matched by grep (SOURCE_RE, EXCLUDE_RE, EXT_RE are user regexes; bash `=~` on Git Bash may lack the GNU extensions grep has).
- Differences from the old scripts, all in edge cases no case tested:
  - harness-check, a SKILL.md that cannot be read: the old `wc` printed its error and then paired every later count with the wrong file (a false over-budget warning for another skill); now bash prints the read error and the counts stay right.
  - harness-check, CLAUDE.md and a shipped source both unreadable: same messages, the shipped source's grep error now first. With only one of them unreadable the output is unchanged.
  - harness-check, a CLAUDE.md that grep calls binary (invalid UTF-8) whose block holds a matching citation: grep 3.5+ may print one `binary file matches` line more. CLAUDE.md is read this way only where `scripts/install-harness.sh` exists (this repository).
  - harness-check under mawk or BSD awk, a packet awk cannot open: the shared awk stops there, so the doc facts are lost as well (gawk goes on). Docs awk cannot open are left out of the shared awk and reported as before.
  - validate.sh, a hook that prints invalid UTF-8 in a UTF-8 locale: the old `grep -v` called it binary, printed `binary file matches` and could take a two-line output for a one-line `skip:` opt-out; now the lines are read as text.
  - deviation scan: `$LINENO` in the ERR-trap message moved with the code.

## Confusions

None.
- Close-out 2026-12-26, decided by the orchestrator: status `done`. orchestrator's Git Bash `validate.sh quick` on eb0bd18 (2026-12-26), after all four Phase 19 stories landed: exit 0, 269 s wall (394 s before Phase 19, -32%), 175 passed / 4 n/a, System handles +21,376.
