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
- [x] 7. A/B after a reboot, without and with the Defender exclusion (AC7) — with the exclusion only, no reboot (D1).
- [ ] 8. Evidence, TEST_MATRIX row, ROADMAP, backlog, `human_review`.

## Acceptance Criteria

- [x] AC1 profile at the base
- [x] AC2 installer cuts
- [x] AC3 story-worktree cuts
- [x] AC4 harness-check cuts
- [x] AC5 differential proof, suite green
- [x] AC6 at least 30% fewer external commands
- [x] AC7 A/B, 2m00s statement (D1 ratified)

## Validation

- [x] `bash scripts/validate.sh quick` — rung green, message trace clean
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

## Cuts against the profile (AC1)

| Profiled line (AC1) | Commands | Cut |
| --- | --- | --- |
| install-harness.sh:367 `cp -p` per created file | 718 | one tar pipe before the loop (`precopy_new_files`) |
| install-harness.sh:356–357 `cmp -s`, `tr` | 583, 94 | one `git hash-object` for a local `--update` (`load_same_as_source`) |
| install-harness.sh:128 `mkdir -p` | 377 | folders made by tar |
| install-harness.sh:118, 120, 942 `dirname`, `basename` | 131, 130, 133 | `split_path`; `cd` then `cd -P .` |
| install-harness.sh:968 `date` | 130 | kept: `printf %()T` needs bash 4.2 (see Notes) |
| install-harness.sh `merge_claude_md` `mkdir -p "$(dirname …)"` (below the table's cutoff, once per fresh CLAUDE.md) | — | `make_parent` |
| story-worktree.sh:57 `dirname`, :60 `sed` | 154, 154 | `${0%/*}`; first line of the cached list |
| story-worktree.sh:117, 335 `git worktree list` in `find_worktree`, `refuse_leftover` | 148, ~40 | one read in the preamble, again after `worktree add` |
| story-worktree.sh:86–88 `$(main_ref)` fork and the repeated `rev-parse --verify` | 145, 144 | `main_ref` sets `MAIN`; verify only a `DEVIATION_MAIN` |
| harness-check.sh:15 `dirname` and subshell | 99 | builtins |
| harness-check.sh:30–39 two `find`, two `sort`; :576 `find`, `sort` | 99 each | one `find`, one `sort` |
| harness-check.sh:570–572 `$(budget_or_default …)` | 3 forks per run | `printf -v` |
| harness-check.sh:554–555 two `grep` (TEST_MATRIX) | 98, 99 | one `read` loop |
| harness-check.sh:585–594 `grep`, `awk`, `wc`, `tr` (CLAUDE.md block, backlog length) | 78 and under | one `awk`; `mapfile` |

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

## A/B (AC7)

Base `eefc782` and branch `4f3bbb4` (scripts as `5852d48`), each a `git clone
--shared` checkout in `F:\harness-tmp\ab`, `TESTS_JOBS=8 bash tests/run.sh`,
`TMPDIR=/f/harness-tmp`, one run at a time, round 2 in the swapped order. The
human's Defender exclusion was in place (`F:\harness-tmp`, `C:\Program Files\Git`;
it cannot be read back without admin rights). No reboot: about 2.21M System
handles at the start. Other sessions ran no suites during the runs. All four runs:
`all 146 case(s) passed.`

| Run (in order) | real | user | sys | user+sys |
| --- | --- | --- | --- | --- |
| round 1: base `eefc782` | 8m40.6s | 4m08.5s | 13m54.4s | 18m02.9s |
| round 1: branch | 6m55.6s | 3m16.8s | 10m32.5s | 13m49.3s |
| round 2: branch | 6m41.8s | 3m14.0s | 10m32.5s | 13m46.5s |
| round 2: base `eefc782` | 7m25.0s | 3m58.7s | 13m18.7s | 17m17.4s |

CPU (user+sys): −23.4% in round 1, −20.3% in round 2, mean −21.9%. Wall: −20.2% and
−9.8%, mean −15.4% (8m02.8s → 6m48.7s); the branch is faster in both orders.

Defender exclusion: no gain that shows. Without it, the AC1 base run took 7m48.3s and
the AC6 branch run 6m14.3s (single traced runs); with it, base 7m25s–8m41s and
branch 6m42s–6m56s. The handle count grew between the runs, which slows every
process creation, so the exclusion's effect cannot be separated from that drift; it
is at most small.

Target: 2m00s is not reached. The branch takes about 6m49s, 4m49s over. The bound
is still process creation (sys time 10m32s of 13m47s CPU): the shipped scripts now
start 7.5k external commands per run and the suite itself about 4k plus 4.5k forks
(US-054 profile). Follow-up, as settled at intake: the test-side template (step D,
about 1k+ processes) and fewer or cheaper install and worktree cases; filed in the
backlog.

## Deviations

### D1 — AC7 measured only with the exclusion, without a reboot  (status: ratified)
- Planned: A/B after a reboot, two rounds without and then two rounds with the
  human's Defender exclusion (AC7 proof method, `[INVARIANT]`).
- Actual: the human added the exclusion before the runs and chose not to reboot
  ("ko reboot"). Two rounds ran with the exclusion; the "without" side is the AC1
  and AC6 single runs from earlier the same day.
- Crosses invariant: AC7 proof method.
- Why: a reboot would end every running session; the exclusion cannot be removed
  and re-added without the human's admin shell.
- Resolution: ratified by the human on 2026-12-25 ("chap nhan D1"), after the
  supervise report.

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
- 2026-12-25: A/B with the human's exclusion and no reboot (D1, open): CPU −21.9%,
  wall −15.4%; 2m00s not reached. Follow-up filed in the backlog.
- 2026-12-25: rebased onto local main `9568f29` (US-059..062, 064..067, 069..072 of
  the "Phase còn lại trong roadmap" session, not pushed). One conflict, the `ROOT`
  lines of `harness-check.sh`: kept the builtins with US-071's `exit 2`. Checked
  that US-064/US-065 code in `story-worktree.sh` calls neither `$(main_ref)` nor
  `git worktree list` after a change. `validate.sh quick`: 156 passed, 1 n/a; red on
  other stories' message-trace entries and shellcheck findings, the two ROADMAP
  lines naming US-063, and three SC2154 of this story (fixed in `7e6efec`). The
  result was sent to that session, which reuses it as its final pass.
- 2026-12-25: supervise (fresh agent) on `c71c0f6`: Declared Files, differential
  (34/34 against base `9568f29`), the AC6 counts and the A/B logs verified; the rung
  red only on other stories. Defects taken: the installer had become bash 4.2-only
  (`declare -A`, `mapfile`, `printf %()T`), while US-030 records it as bash 3.2
  compatible for `curl | bash` on macOS: path sets are now newline-separated
  strings, a `read` loop replaces `mapfile`, `date` is back. A linked
  `docs/stories/epics` folder was no longer read by harness-check (the epic glob
  followed it, `find` does not): the old loop runs again in that case only, with a
  new differential scenario (a junction). The packet and backlog now keep the
  workpad's caveat on the Defender result. The commits that the measurements ran on
  were rewritten by the rebase: `006e03f` → `25b1191`, `135bb5d` → `8648498`,
  `5852d48` → `ee86268`, `4f3bbb4` → `ebf1c6d` (same scripts); the old ids are cited
  where a run used them. No bash 3.2 is on this machine and no CI job runs one:
  the 3.2 compatibility is checked by reading, not by a run.
- 2026-12-25: rebased onto local main `f6f0da6` (the other session's fixes landed
  first, by agreement), no conflict. `validate.sh quick` green: 156 passed, 1 n/a.
  Status `in_progress → human_review`: D1 ratified, evidence written, rung green.
  Open for the human: a failed install can leave more new files than before (all
  new files are copied before the loop); output and exit code are unchanged.
- 2026-12-25: the human accepted the failed-install file state ("duyet ca 2") and
  approved landing. `human_review → merging → done`: backlog item archived, ROADMAP
  ticked, local main fast-forwarded; the other session pushes.
- The machine is near its handle limit (about 1.89M System handles, WSL refuses
  to start): AC7 waits for a reboot. Iterate with `TESTS_ONLY`.

## Confusions

- None so far.
