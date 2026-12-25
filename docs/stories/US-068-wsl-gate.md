# US-068 Run a Validation Rung Inside WSL

## Status

human_review

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None.

## Product Contract

On the maintainer's Windows machine, every Windows process that Git Bash or
`cmd.exe` creates leaks a few kernel handles into the System process (PID 4).
Only a reboot returns them. One `validate.sh quick` creates about 18,000 processes
and leaks about 80,000 handles. Each process also takes about 150 ms to start,
which is why the rung takes about 8 minutes. Measured on 2026-12-25:

| Spawn | Handles leaked per spawn | ms per spawn |
| --- | --- | --- |
| Git Bash external command (fork + exec) | ~2.2 | 147 |
| Git Bash `$( … )` subshell (fork only) | ~1.2 | 49 |
| `cmd /c exit` | ~1.5 | 102 |
| WSL `/bin/true` | ~0 | 8 |

Processes inside WSL2 are Linux processes in a VM, not Windows processes, so they
leak nothing and start about 18 times faster.

`bash scripts/wsl-gate.sh [rung]`, run from Git Bash in this repository or in one
of its worktrees, runs `scripts/validate.sh <rung>` (default `quick`) inside WSL.
It runs on a copy of the checkout on WSL's own file system: the current branch's
history, plus every uncommitted change (staged, unstaged, deleted, and untracked
files that are not ignored). It prints which commit and which changes the copy
holds, and exits with the rung's exit code. Then it deletes the copy.

The script is repo-local, like `.harness/quick`. It works around this machine's
kernel driver and is not shipped to consumers. It does not replace the Git Bash
run: Windows behaviour (CRLF, `cygpath`, NTFS) is only proved on Windows.

## Relevant Product Docs

- `docs/ROADMAP.md` → Working Notes (the handle-leak note)
- `docs/HARNESS_BACKLOG.md` → "Shipped Scripts Create Most of the Quick Gate's
  Processes" (the other half: fewer processes in Git Bash)
- `.harness/quick`, `scripts/validate.sh`

## Acceptance Criteria

- AC1: `bash scripts/wsl-gate.sh` runs `validate.sh quick` inside WSL on a copy
  holding HEAD's history plus the working tree's staged, unstaged, deleted and
  untracked-but-not-ignored changes, and exits with the rung's code. The copy is
  removed afterwards; `WSL_GATE_KEEP=1` keeps it and prints its path. An optional
  rung argument picks another rung. `TESTS_JOBS`, when set, reaches the rung.
- AC2: When `wsl.exe` is missing, or the WSL command fails before the rung starts,
  the script exits 2 and names the cause. The message says that the rung did not
  run, and how to run it in Git Bash instead (`bash scripts/validate.sh <rung>`).
  It never reports a pass.
- AC3: A `tests/run.sh` case drives the script with stub `wsl.exe` and `wslpath`
  commands on `PATH`, so it runs on Linux CI and in Git Bash. The case proves:
  - A modified file, a staged file, an untracked file and a deleted file all
    reach the copy, and an ignored file does not.
  - The rung's exit code passes through, both 0 and non-zero.
  - The copy is removed.
  - A failing `wsl.exe` gives exit 2 with the message.
- AC4: `harness-check` lists `scripts/wsl-gate.sh` in `local_only_scripts` with
  the reason. A real run on the maintainer's machine is recorded in Evidence:
  `bash scripts/wsl-gate.sh` passes, with its wall time and System handle delta
  set against a Git Bash run.
- AC5: `bash scripts/validate.sh quick` is green; `docs/TEST_MATRIX.md` has a row;
  the ROADMAP Working Notes say when to use the script and when the Git Bash run
  is still needed.

## Design Notes

- Copy: `git bundle create <tmp> refs/heads/<branch>` (or `HEAD` when detached),
  then `git clone -b <branch>` inside WSL. This keeps the branch name, so scripts
  that read it behave the same. Overlay: tar of `git diff --name-only HEAD`
  (not the deletions) plus `git ls-files -o --exclude-standard`, NUL-separated.
  Then remove `git diff --name-only --diff-filter=D HEAD`. This works from a
  worktree, whose `.git` file points at a Windows path WSL git cannot follow.
- Paths cross with `cygpath -w` on the Windows side when it exists, and
  `wslpath -u` on the WSL side. `MSYS_NO_PATHCONV=1` on the `wsl.exe` call.
- The copy lives under WSL's `mktemp -d`, on ext4, not `/mnt/*`: 9p file access
  would undo the speedup.
- `WSL_GATE_DISTRO` adds `-d <name>`; unset uses the default distro.
- A missing `shellcheck` inside WSL is already reported by `.harness/quick` as a
  `skip:` line, so the rung ends "passed with 1 skipped check(s)" and never reads
  like a full run.

## Invariants & Flex

- `[INVARIANT]` Nothing shipped changes: the install manifest, `validate.sh`,
  `.harness/quick` and the skills stay as they are.
- `[INVARIANT]` The script never reports a pass for a rung that did not run.
- `[INVARIANT]` AC3's proof runs without a real WSL.
- `[FLEX]` Variable names, message wording, the case name, the temp layout.

## Declared Files

```files
scripts/wsl-gate.sh
scripts/harness-check.sh
tests/run.sh
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
docs/stories/US-068-wsl-gate.md
docs/stories/US-068-wsl-gate.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | |
| Integration | `tests/run.sh` case with stub `wsl.exe`/`wslpath` (AC3) |
| E2E | A real `bash scripts/wsl-gate.sh` run on the Windows machine, with time and System handle delta (AC4) |
| Platform | |
| Release | |
| Model/Property | |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- A planned interface, signature, dependency, or data model does not work as
  specified and must change.
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.
- The only way to make something pass is a workaround, `TODO`/`FIXME`/`HACK`,
  or a suppressed warning / type error.
- An architecture constraint must be bent.

## Harness Delta

None yet.

## Workpad

Execution state lives in `docs/stories/US-068-wsl-gate.workpad.md`.

## Evidence

- Commits on `story/US-068-wsl-gate`, rebased onto main `c12e16b`: `7ca1f1e`
  (the script, the stub case, the `local_only_scripts` entry, matrix row and
  Working Note; the rebase also made its two `cd` calls `CDPATH='' cd --`), then
  the close-out commit (the `local_only_scripts` comment no longer cites this
  story's ID, which harness-check now rejects; exec bit; this evidence).
- AC1–AC3: `TESTS_ONLY="wsl_gate_copy_and_exit_codes manifest_script_not_shipped
  script_conventions" bash tests/run.sh` — 3 of 3 passed. Mutation checks in the
  workpad (skipping the deletions, dropping the `started` marker) each fail the case.
- AC4: `local_only_scripts` lists `scripts/wsl-gate.sh` with its reason. Real runs
  on the maintainer's machine, 2026-12-25, one at a time, System (PID 4) handle
  count read with `(Get-Process -Id 4).HandleCount` just before and after:

  | Run | Exit | Wall | System handles | Final line |
  | --- | --- | --- | --- | --- |
  | `bash scripts/wsl-gate.sh` (quick in WSL Debian) | 0 | 23 s | 2,812,455 → 2,812,849 (+394) | `=== validate:quick passed with 13 skipped check(s) ===` |
  | `bash scripts/validate.sh quick` (Git Bash) | 0 | 450 s | 2,812,953 → 2,850,450 (+37,497) | `=== validate:quick passed with 4 skipped check(s) ===` |

  WSL: 164 cases passed, 12 n/a (10 `scout_enrich_*`/`python_streams_code_page`:
  no tree-sitter-language-pack in WSL; 2 junction cases: Windows only), and
  `skip: shellcheck not installed` — the WSL run does not lint. Git Bash: 172
  passed, 4 n/a (Linux-only cases), shellcheck 0.12.0 ran. About 20 times faster
  and about 95 times fewer leaked handles; the deltas include whatever else the
  machine did in each window.
- AC5: the Git Bash quick run above is green (exit 0). `docs/TEST_MATRIX.md` row
  US-068; ROADMAP Working Notes say when to use each run.
- Targeted: shellcheck 0.12.0 clean on `scripts/wsl-gate.sh`,
  `scripts/harness-check.sh`, `tests/run.sh`; `bash tests/script-conventions.sh` ok;
  `bash scripts/harness-check.sh` passed.
- Rework (supervise findings, 2026-12-25): every `git diff` that builds the copy
  runs with `--no-renames`, so a staged `git mv` deletes its old path in the copy;
  a failing `mktemp`, `git diff`, `git ls-files` or `cat` before WSL exits 2 with
  the cause and the Git Bash command. The case adds a staged `git mv` (old path
  absent, new present) and a stub `mktemp` that fails (exit 2, message).
  Red-before: without `--no-renames` the case fails "a staged rename deletes its
  old path in the copy" (the copy held `before.mv` and `after.mv`); with it but
  without the `not_run` guards it fails "mktemp fails" (exit 1, no output).
  Reruns: shellcheck 0.12.0 clean on `scripts/wsl-gate.sh tests/run.sh`;
  `bash tests/script-conventions.sh` ok; `bash scripts/harness-check.sh` passed (84
  packets); `TESTS_ONLY="wsl_gate_copy_and_exit_codes manifest_script_not_shipped"`
  2 of 2 passed; real `bash scripts/wsl-gate.sh` (with the fix uncommitted, so it
  rode the overlay) exit 0 in 22 s, 164 passed, 12 n/a, `passed with 13 skipped
  check(s)`. The Git Bash quick run was not repeated (System handles ~2.85M).
