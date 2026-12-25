# US-088 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-088-story-worktree-fewer-processes.md. -->

**Environment:** `windows:F:/Projects/harness-scaffold.worktrees/US-088@5a35a2c` (tests in WSL Debian, bash 5.2)

## Plan

- [x] 1 `list-packets.sh`: functions before a sourced-return guard; standalone part unchanged in output; `sort <<<`
- [x] 2 `story-worktree.sh`: source the lister (fallback to `bash` for an older copy or none), list once per run
- [x] 3 `story-worktree.sh`: lazy git calls (caller top, origin, git folder), `exec` in `$( )`, no `<( )`/pipes where a variable does, bash in place of `ls -A`, `sed`, `grep`
- [x] 4 New case for the `ls -A` paths without one; full suite; counts

## Acceptance Criteria

- [x] AC1 standalone lister output and exit codes unchanged (old vs new, 9 argument forms, identical)
- [x] AC2 sourced lister, one listing per run, old-copy/missing fallback (`packet_listers_agree` "no lister" sub-run)
- [x] AC3 lazy and single git calls
- [x] AC4 counts below
- [x] AC5 full suite green, new case green on old and new scripts
- [x] AC6 shellcheck, conventions, harness-check

## Validation

- [x] `bash scripts/list-packets.sh` old vs new for "", `--all`, `--workpads`, `--ref main`, `--ref main --all`, `--ref nosuch`, `--bogus`, `--ref`, `-h`: identical stdout+stderr and exit code (Git Bash).
- [x] WSL `TESTS_ONLY=<31 story-worktree and lister cases> bash tests/run.sh`: all passed, before and after.
- [x] WSL `TESTS_ONLY=story_worktree_remove_git_dir_entries` against the new scripts and against main's two scripts: passed both.
- [x] WSL full `bash tests/run.sh`: 165 passed, 12 not applicable, message trace clean.
- [x] Git Bash `shellcheck scripts/story-worktree.sh scripts/list-packets.sh tests/run.sh`: clean; `bash tests/script-conventions.sh`: ok; `bash scripts/harness-check.sh`: pass.

## Deviations

None.

## Notes

- 2026-12-25: decided by the orchestrator's delegate: no merge of the
  origin/HEAD and main-candidate git calls into one `for-each-ref` or one
  multi-argument `rev-parse`. Checked against git's rules: `for-each-ref` skips
  a dangling origin/HEAD that `symbolic-ref` still names (the warning text
  would change), `%(symref:short)` shortens strictly where `symbolic-ref
  --short` does not, and a multi-argument `rev-parse` cannot keep both
  `--quiet` for missing candidates and the "ambiguous" error of
  `--symbolic-full-name`. They now cost one process each (`exec`), not two.
- Decided by the delegate: `check_blockers` reads the packet into a variable
  and pipes it to awk with a here-string (2 processes, not 3). Same result for
  text: trailing blank lines change nothing in that awk program. A packet with a
  NUL byte would add bash's "ignored null byte" warning; packets are markdown.
- Decided by the delegate: `cmd_start` knows whether the story branch exists
  from `find_branch`'s `for-each-ref` (now `%(refname) %(refname:short)`),
  read a few steps earlier in the same run, instead of a `rev-parse --verify`.
- Decided by the delegate: not done, as it changes behaviour, though it would
  save two processes per `git fetch`: `--no-auto-maintenance`. The refuse_mounts
  `$(cd && pwd -P)` fork is left: it runs only off Windows (Git Bash returns
  before it).
- Process creations, WSL strace (`-f`, execve/clone/fork/vfork) over the same
  31 cases (`packet_listers_agree`, every `story_worktree_*` that runs on
  Linux), counted inside processes that exec `story-worktree.sh` or
  `list-packets.sh`:

  | run | all processes | in story-worktree.sh | in list-packets.sh | story-worktree launches |
  | --- | ---: | ---: | ---: | ---: |
  | before (main 5a35a2c), run 1 | 6,805 | 4,406 | 278 (143 launches) | 255 |
  | before, run 2 | 6,842 | 4,475 | 290 (147 launches) | 270 |
  | after | 5,339 | 3,343 | 10 (15 launches) | 277 |

  About −1,500 processes (−22%) over these cases; per story-worktree launch
  (lister included) 17.6–18.4 before, 12.1 after. The launch count varies
  between runs (background template builds), so compare per launch. The
  remaining ones are mostly git's own children (fetch: maintenance, rev-list,
  sh and upload-pack for the local remote).
- Close-out 2026-12-26, decided by the orchestrator: status `done`. orchestrator's Git Bash `validate.sh quick` on eb0bd18 (2026-12-26), after all four Phase 19 stories landed: exit 0, 269 s wall (394 s before Phase 19, -32%), 175 passed / 4 n/a, System handles +21,376.
