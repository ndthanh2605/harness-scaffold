# US-093 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-093-check-installer-scout-processes.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-093@e0bee24` (branch
`story/US-093-check-installer-scout-processes`); tests in WSL Debian clones `~/w-US-093`, `~/w-US-093b`.

HEAD: e0bee24

## Plan

- [x] 1 Profile the target cases on `main` (WSL strace, per case: process creations, Python execs)
- [x] 2 Profile single installer runs and harness-check runs (exec lists)
- [x] 3 Cut Python starts of `--with-scout` (AC1)
- [x] 4 Cut the history pipeline, retired-files pipeline and repeated hash-object of `--update` (AC2)
- [x] 5 One process per interpreter in `scout-hook.sh` (AC3)
- [x] 6 Case-body cuts in the scout and install cases (AC4)
- [x] 7 Old-vs-new comparisons, full suite in WSL, Git Bash runs of the touched cases (AC6)
- [x] 8 Measure after (AC5)

## Acceptance Criteria

- [x] AC1 `--with-scout`: Python 5 starts -> 2 (WSL exec list of one `--update --with-scout`: 17 -> 14 execs; py 5 -> 2)
- [x] AC2 `--update` history: one `git log`; retired loop in-shell; blobs reused
- [x] AC3 `scout-hook.sh`: `$(exec "$python" "$script" 2>/dev/null <<< "$payload")`
- [x] AC4 case bodies (assertion map below)
- [x] AC5 counts below
- [x] AC6 comparisons and suite runs below

## Validation

- [x] WSL full `bash tests/run.sh` on 9393611: 167 passed, 12 n/a (Linux n/a set as on main)
- [x] Git Bash `TESTS_ONLY=` scout_install_refusals scout_install_modes scout_python_isolated scout_install_status scout_registered_command scout_install_merge scout_hook_wrapper install_update_names_retired_files install_update_names_local_edits: all 9 passed
- [x] Git Bash `TESTS_ONLY=` install_update_byte_fallbacks install_update_hash_object_fails install_update_current_claude_block install_gitattributes_merge install_update_keeps_seeds install_survives_windows_commit install_update_names_claude_block install_update_without_history install_update_backup_fails: all 9 passed
- [x] Old-vs-new installer (main's `install-harness.sh` vs this branch's) on a clone of the real repository: targets installed from 40, 120, 250 and 400 first-parent commits back, a managed script and a skill edited, then `--update --dry-run`, `--update`, `--update --with-scout`: output (paths and backup stamps normalised) and target trees identical, 12/12
- [x] Old-vs-new on synthetic history (a commit that adds nine manifest entries with names that test byte order: `docs/10.md`, `docs/9.md`, `docs/A.md`, `docs/a b.md`, `docs/_x.md`, `docs/é.md`, two skills, one edited; then a commit that drops them): identical output and trees with mawk (WSL) and gawk (Git Bash), 8 retired lines in the same order, the edited non-skill file left out as before
- [x] `shellcheck` 0.12.0 on `scripts/install-harness.sh scripts/scout-hook.sh tests/run.sh`: clean
- [x] `bash tests/script-conventions.sh`: ok (bash 3.2 rules for the installer and the hook)
- [x] `bash scripts/harness-check.sh`: passed

## Profile and decisions

Method: `strace -f -e trace=execve,clone,clone3,fork,vfork` (from `~/hp-strace`), one
case per run (`TESTS_JOBS=1 TESTS_ONLY=<case>`), creations counted from clone/fork
results without CLONE_THREAD, Python as successful execs whose path holds
`python` (this includes the bash stubs named python3/python/py in the scout
cases). The baseline run (`validate_skip_nonzero`) is 25 creations; numbers below
include it. Scripts: scratchpad `u93prof.sh`, `u93cmd.sh`, `u93inst.sh`, `u93ev.sh`.

What was left after Phase 19 (exec lists of single runs):

- Installer without `--with-scout`: 3-5 processes per run on a source without
  history; from a source with history (every suite fixture) `--update` added the
  history pipeline (subshell, git, awk, sort), the retired-files pipeline
  (function subshell, awk, git cat-file, awk, sort, loop subshell, `$( )`), and
  one `git hash-object --stdin` per replaced file (21 in
  `install_update_names_claude_block`).
- Installer with `--with-scout`: five Python starts per run (find, check,
  check again in register, write, `--status`); on Windows the first goes through
  `py`, which starts a second process.
- `scout-hook.sh`: three processes per interpreter tried (`$( )`, printf, Python).
- `harness-check.sh`: 4 processes for a repo with no story in review, 13 with
  one (`git log -G`, `git diff -G`, the declared-files awk, `git diff`,
  `git ls-files --others`, `git diff` of the matrix, two `git log`, the message
  awk). Not changed, decided by the orchestrator's delegate: the candidate merges
  each change behaviour in an edge case. Folding `diff -G` into the matrix diff
  differs from git's pickaxe under `diff.algorithm` or textconv settings; one
  `git log -p --raw` for both logs loses the path-limited history
  simplification of the matrix log; reading the declared files in the message
  awk makes mawk stop at an unreadable packet, where the separate awk went on.
  On Git Bash the full-fixture runs (`status_gate_*`) are bound by bash and awk
  CPU (15,500 traced commands, 1.5 s idle), not by processes.
- `validate.sh`: `out="$("$hook" 2>&1)"` keeps a fork, but `exec` would change
  the error text of a hook that cannot be executed; left as is.
- `scout-enrich.py` starts no process.

Decisions (decided by the orchestrator's delegate):

- D-a The `--with-scout` program runs with `-c` through each name, as
  `find_python` did (so the `py` launcher sees the same arguments as before),
  and prints `<interpreter>\037<result>`. Its stderr is hidden until it has
  printed the interpreter, as `find_python` hid it, and then moves to fd 3, the
  installer's stderr. Windows does not pass fd 3 to a native program, so there a
  traceback of a crashing merge program stays hidden (`Python failed` is still
  printed); on Linux and macOS it shows as before. No case can make the merge
  program crash.
- D-b The merged settings text is printed after `add\037` with a final `.`, kept
  in a bash variable and written with `printf '%s'` (JSON holds no NUL byte; the
  bytes, BOM and CRLF included, are proven by `scout_install_merge` on Git Bash
  and in WSL).
- D-c `register_scout` uses `check_scout`'s result: between the two only the
  installer's own manifest and scout files are copied, and none is
  `.claude/settings.json`.
- D-d `HISTORY` holds git's raw lines; `was_shipped` matches
  `" <blob> "?"\t<path>\n"`, which only the new blob of a raw line can match, and
  `history_of` reads the new blob of each line once (the old `sort -u` order is
  not needed: callers look for a match, and `retired_files` sorts its names).
- D-e `retired_files` sorts with an insertion sort in awk under `LC_ALL=C`,
  comparing as strings (as `LC_ALL=C sort`); failure semantics under
  `set -e`/`pipefail` are the old ones (the pipeline status ends the run).
- D-f `was_shipped` uses the blob `load_same_as_source` computed for a target
  file only when the file holds no CR (then its text is its bytes); the cache is
  cleared before `retired_files`, whose files may have been replaced by then.

Where each case-body assertion went (AC4):

- `scout_hook_wrapper`: `rm -f calls` became `: > calls` (each stub appends a
  line, so `[ ! -e calls ]` became `[ ! -s calls ]`: empty means no stub ran);
  `[ "$(wc -l < calls)" -eq 1 ]` became a `mapfile` count of the same lines;
  `run env PATH=… bash` became `PATH=… run bash` when no extra variable is passed
  (`env` stays for `SCOUT_ENRICH=off`).
- `scout_install_merge`: `cmp -s "$i" "$(find "$t/.harness-backup" -name settings.json)"`
  became `cmp -s "$i" "$t"/.harness-backup/*/.claude/settings.json` (the one
  backup path).
- `scout_install_refusals`: `rm -rf "$t.before"` only when it exists; `env` only
  when a variable is passed. `cp -R` and `diff -r` stay.
- `scout_install_modes`: `grep -c`, `grep -qx`, `grep -q` became `has <file>
  <regex> [<count>]`, a bash ERE line reader with grep's count and grep's false
  for a missing file; the patterns are the same text.
- `scout_registered_command`: `| tr -d '\r'` became parameter expansion plus the
  trailing-newline strip the `$( )` did after tr.
- `scout_python_isolated`: `scout_json_root "$WORK"` runs once before the loop
  instead of four times (same value).
- `install_gitattributes_merge`: `{ cat a; cat b; } > want` became
  `cat a b > want`.

Requests for US-092 (shared helpers, not changed here): a `mk_installed_repo VAR`
form (called through `$( )` three times in `scout_install_modes`), a REPLY form
of `file_url` (two subshells per call), and an `ev_commit` that stages and
commits in fewer git processes if git allows it without changing what is
committed.

## Measurements (AC5)

Per case, WSL, process creations before (main e0bee24) -> after, only cases that
changed; Python column counts real interpreters and the stubs:

| case | creations | python execs |
| --- | ---: | ---: |
| scout_install_modes | 285 -> 224 | 49 -> 19 |
| scout_install_merge | 213 -> 171 | 65 -> 30 |
| scout_install_refusals | 146 -> 128 | 30 -> 22 |
| scout_hook_wrapper | 161 -> 100 | 15 -> 15 (stubs) |
| scout_install_status | 59 -> 50 | 20 -> 11 |
| scout_python_isolated | 53 -> 45 | 10 -> 7 |
| scout_registered_command | 50 -> 43 | 8 -> 5 |
| install_gitattributes_merge | 240 -> 197 | |
| install_update_names_claude_block | 176 -> 145 | |
| install_update_names_local_edits | 166 -> 141 | |
| install_update_byte_fallbacks | 156 -> 146 | |
| install_update_keeps_seeds | 146 -> 143 | |
| install_update_names_retired_files | 98 -> 85 | |
| install_update_hash_object_fails | 92 -> 79 | |
| install_gitattributes_every_mode | 90 -> 87 | |
| install_update_current_claude_block | 88 -> 73 | |
| install_update_backup_fails | 69 -> 63 | |
| install_gitattributes_symlink | 68 -> 62 | |
| install_source_problems | 54 -> 51 | |

All 65 target cases (scout_*, install_*, harness_check_*, evidence_*,
status_gate_*, story_id_citation, citation_*): 4,982 -> 4,605 creations
(3,357 -> 2,980 without the 25 of each run's driver, -11%), Python execs
223 -> 135. The other 46 cases are unchanged (harness-check and validate.sh
were not changed). Single installer runs in WSL: `--update --with-scout`
17 -> 14 execs with Python 5 -> 2; a local `--update` from a source with history
loses the awk, sort and pipeline subshell of the history read and three
processes of the retired-files read.

Git Bash, `TESTS_JOBS=1 TESTS_ONLY="scout_install_modes scout_install_merge
scout_install_refusals scout_hook_wrapper install_gitattributes_merge
install_update_names_claude_block"`, two runs each, alternating: main 74.5 s and
74.6 s wall (user+sys 58.2 s and 57.9 s); this branch 67.4 s and 62.2 s wall
(user+sys 48.5 s and 48.8 s), about -16% CPU. One `--update --with-scout` on a
slim fixture: 1.35-1.50 s -> 1.20-1.23 s; one `--update`: 0.81-0.82 s ->
0.76-0.77 s.

## Deviations

None.

## Notes

- 2026-12-26: worktree from main e0bee24; profile, cuts, comparisons and suite
  runs as above. Committed 9393611.

## Confusions

- `wsl -- bash -lc '<cmd>'` expands `$var` in a second shell, so a quoted
  `TESTS_ONLY=$c` became empty and the whole suite ran under strace once; the
  scripts are now run from files.
- Close-out 2026-12-26, decided by the orchestrator: status `done`. Git Bash `validate.sh quick` on a039c5c (orchestrator, 2026-12-26, all three Phase 20 stories landed): exit 0, 226 s wall (269 s after Phase 19, 394 s before it), 175 passed / 4 n/a, System handles +17,876.
