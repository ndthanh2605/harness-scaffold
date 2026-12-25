# US-063 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-063-fewer-processes-shipped-scripts.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-063-fewer-processes-shipped-scripts@eefc782`

## Plan

- [x] 1. Profile at the base (AC1): traced full run, counts per script and line.
- [x] 2. `install-harness.sh` (AC2): batched hash compare in update mode, batched
  `tar` copy of created files, builtins for path and date handling.
- [x] 3. `story-worktree.sh` (AC3): preamble, one `git worktree list` read.
- [x] 4. `harness-check.sh` (AC4): `ROOT`, budgets, file lists.
- [x] 5. Differential proof per script (AC5), targeted `TESTS_ONLY` runs.
- [x] 6. Traced profile on the branch (AC6).
- [ ] 7. A/B after a reboot, without and with the Defender exclusion (AC7).
- [ ] 8. Evidence, TEST_MATRIX row, ROADMAP, backlog, `human_review`.

## Acceptance Criteria

- [x] AC1 profile at the base
- [x] AC2 installer cuts
- [x] AC3 story-worktree cuts
- [x] AC4 harness-check cuts
- [x] AC5 differential proof, suite green
- [x] AC6 at least 30% fewer external commands
- [ ] AC7 A/B, 2m00s statement

## Validation

- [ ] `bash scripts/validate.sh quick` — rung green, message trace clean
- [x] differential scenarios, base vs branch — same stdout, stderr, exit, tree
- [x] traced full run — external commands per script

## Profile (AC1)

Base `63287d1` (the shipped scripts are the same at `eefc782`), 2026-12-25, idle
machine apart from this run, 12 CPUs, `TESTS_JOBS` 8. Method: the full run's own
message trace (`BASH_ENV`, US-043) kept in a scratch folder (one-line patch of a
scratch clone: `TRACE="${PROF_TRACE_DIR:-$WORK/trace}"`), then every traced
command word that is not a builtin, keyword or function of the scripts counted
per `file:line`. Forks without an exec (`$( )` of builtins) are not counted.

`TESTS_TIMES=30 bash tests/run.sh`: all 146 passed; real 7m48.3s, user 4m12.9s,
sys 14m23.3s; wall ms: setup 1976, cases 413013 (8 in parallel), message trace
3429. Slowest: install_update_current_claude_block 109 s, scout_install_modes
105 s, scout_install_merge 100 s, install_gitattributes_merge 78 s,
story_worktree_blocked_by_format 73 s. CPU 18.6 min over 6.9 min of cases: about
2.7 CPUs busy, so each process is slow, not the CPUs few.

External commands of the shipped scripts: 11,050 in total.

| Script | Commands |
| --- | --- |
| install-harness.sh | 4,201 |
| story-worktree.sh | 3,183 |
| harness-check.sh | 2,918 |
| deviation-scan | 444 |
| new-story.sh | 157 |
| validate.sh | 147 |

By command: git 3,243, awk 1,107, grep 1,003, cp 820, dirname 632, cmp 630,
sort 551, mkdir 466, find 447, tr 439, sed 282, wc 240, curl 156, mktemp 141,
basename 130, date 130.

Hottest lines:

| Commands | Where | What |
| --- | --- | --- |
| 718 | install-harness.sh:367 | `cp -p` per created file (`write_source_file`) |
| 583 | install-harness.sh:356 | `cmp -s` per file (`same_ignoring_cr`) |
| 377 | install-harness.sh:128 | `mkdir -p` of a missing folder (`make_parent`) |
| 200 | install-harness.sh:150 | `source_git` (history) |
| 154 each | story-worktree.sh:56, 57, 60 (git, sed), 67 | preamble: toplevel, `dirname`, first `worktree list`, `remote get-url` |
| 142–148 | story-worktree.sh:74, 77, 83, 88, 91, 117 | `main_ref`, `resolve_main`, `find_worktree` |
| 154 | harness-check.sh:298 | awk over packets (one per run, needed) |
| 133, 131, 130, 130 | install-harness.sh:942, 118, 120, 968 | `dirname`, `dirname`, `basename`, `date` once per install |
| 99 each | harness-check.sh:15, 30, 35, 39 (find, sort), 555, 554, 576 (find, sort) | fixed per run |
| 94 | install-harness.sh:357 | `tr` (CR fallback) |

Handle cost (measured by the `multi-harness` session, 2026-12-25, System PID 4
`HandleCount`): a Git Bash external command about 2.2 handles and 147 ms; a `$( )`
fork about 1.2 and 49 ms; a builtin about 0. One full quick gate about 80k.

## Differential proof (AC5)

Driver kept outside the repo (scratchpad `diff/diff.sh`): base copies of the three
scripts from `eefc782` and the branch copies run on the same scenarios, each side
in its own folder; stdout, stderr (paths and the backup stamp made neutral), exit
code, and for the installer and story-worktree the resulting tree (type, mode,
sha1 per path) or worktree list and branch tips are compared. Commits use a fixed
author date, so both sides make the same commit ids.

- Installer, 19 scenarios: fresh, again, `--merge` over own docs/scripts,
  `--force` over edits, `--dry-run`, `--update` when current, with CRLF files,
  with edits (managed file, CRLF script, deleted file, seed, skill), `--update
  --dry-run`, `--update` on a non-install, own CLAUDE.md, `--with-scout` fresh and
  `--update --with-scout`, target given with a trailing slash, as `./rel`, as
  `<dir>/sub/../<name>`, under a missing parent, `--help`, and a target where a file
  named `.harness` blocks a folder (tar fails, the per-file fallback runs).
- harness-check, 14 scenarios: clean install called by absolute path, as
  `scripts/harness-check.sh`, and from inside `scripts/`; a story tree with root and
  epic packets, workpads, a deeper epic file, a one-digit epic folder, an artifacts
  folder, a folder named `US-010-dir.md`, a high-risk bundle and a bad status;
  TEST_MATRIX without its table and with CRLF; CLAUDE.md without a block and with an
  unclosed block over budget; a backlog without a final newline at and over budget,
  an empty backlog; invalid and low budgets with an extra skill and a nested
  SKILL.md; this repository at HEAD.
- story-worktree, one sequence of 16 steps on a bare origin and clone: start, start
  again, path, start blocked by US-001, start of a bare ID shared by an epic packet,
  start E01-US-003, unknown ID, bad ID, remove, remove again, start, a commit in the
  worktree, remove refused (not landed), remove from inside the worktree,
  `DEVIATION_MAIN=origin/nope`, remove E01-US-003.

Result on `5852d48`: 34 of 34 the same.

## Profile after (AC6)

Branch `5852d48`, same method as AC1: `TESTS_TIMES=30 bash tests/run.sh`, all 146
passed, message trace clean; real 6m14.3s, user 3m12.8s, sys 10m55.8s; wall ms:
setup 2571, cases 319240, message trace 3428. Other sessions ran no suites (their
agents ran no tests), but this is a single run, not the AC7 A/B.

| Script | AC1 | After | Change |
| --- | --- | --- | --- |
| install-harness.sh | 4,201 | 2,380 | −43% |
| story-worktree.sh | 3,183 | 2,561 | −20% |
| harness-check.sh | 2,918 | 1,822 | −38% |
| deviation-scan, new-story.sh, validate.sh | 748 | 748 | 0 |
| Total | 11,050 | 7,511 | −32.0% |

By command after: git 2,971 (−272), awk 1,107, grep 726 (−277), sort 353 (−198),
tr 282, find 239 (−208), cmp 209 (−421), cp 176 (−644), mkdir 150 (−316), dirname 0
(−632), basename 0 (−130), date 0 (−130). Forks of `$( )` without an exec are not
counted (budgets, `main_ref`, the path helpers also lost theirs).

## Deviations

None.

## Notes

- 2026-12-25: intake settled with the human: scope the three shipped scripts only;
  `tar` allowed for created files; AC7 bar 2m00s, measured with a Defender
  exclusion the human sets; a shortfall is recorded and a follow-up opened. The
  ROADMAP ID US-063 is kept (the `multi-harness` session holds US-068).
- 2026-12-25: packet pushed as `eefc782` (quick gate 146/146, real 9m27s with a
  second suite running). `story-worktree.sh start US-063` made this worktree
  from `origin/main` `eefc782`; it is current, so `harness-git-pull` has nothing
  to rebase. Status `todo → in_progress`.
- 2026-12-25: `/tmp` (msys) holds about 33k entries, but it is the Windows
  `%TEMP%`, shared with Chrome and other tools; `tests/run.sh` removes `$WORK` on
  exit, so only killed runs leave folders. Not in scope.
- 2026-12-25: cuts committed as `135bb5d`. A full run then failed only the
  message trace (US-043): a new "could not copy" message had no case and could not
  run anyway (`set -e -o pipefail` exits on a failed pipe first), and the fresh-
  install source check printed "Source file missing" from a new line. Copying after
  the loop also logged files as created before they were (differential scenario
  `copy_blocked`). Fixed in `5852d48`: new files are copied before the loop, the loop
  only logs them, and when tar fails the loop copies them one by one as before, so
  every line and error stays where it was. Full run green, message trace clean.
- 2026-12-25: harness-check reads `docs/stories` as given; a `docs/stories` that is
  itself a symlink was never fully read (the old root `find` did not follow it, the
  epic glob did) and is not a scenario here.
- The machine is near its handle limit (about 1.89M System handles, WSL refuses
  to start): AC7 waits for a reboot. Iterate with `TESTS_ONLY`.

## Confusions

- None so far.
