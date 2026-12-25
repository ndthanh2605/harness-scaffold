# US-068 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-068-wsl-gate.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-068-wsl-gate@677d5f2`

## Plan

- [x] 1 Measure the leak per kind of spawn and pick the approach (done before the packet; numbers in the packet).
- [x] 2 Write `scripts/wsl-gate.sh`: bundle + overlay copy, run in WSL, `started` marker for exit 2.
- [x] 3 Add `case_wsl_gate_copy_and_exit_codes` with stub `wsl.exe`/`wslpath`; mutation-check it.
- [x] 4 List the script in `local_only_scripts`; TEST_MATRIX row; ROADMAP Working Note.
- [x] 5 Real `bash scripts/wsl-gate.sh` run with time and System handle delta (AC4).
- [x] 6 Quick gate and close out (supervise left to the orchestrator that lands the story).

## Acceptance Criteria

- [x] AC1 copy contents, exit code, keep, rung argument, `TESTS_JOBS` (stub case + manual stub trial with `WSL_GATE_KEEP=1` on a detached HEAD)
- [x] AC2 exit 2 with the cause when `wsl.exe` is missing or fails (stub case; missing `wsl.exe` tried by hand)
- [x] AC3 the stub case
- [x] AC4 `local_only_scripts` entry; real run: 23 s, +394 handles vs Git Bash 450 s, +37,497 (packet Evidence)
- [x] AC5 Git Bash quick gate green; matrix row; ROADMAP Working Note

## Validation

- [x] `TESTS_ONLY="wsl_gate_copy_and_exit_codes manifest_script_not_shipped" bash tests/run.sh` — 2 of 2 passed.
- [x] Mutation: skipping the deletions fails "a deleted file is deleted in the copy";
  dropping the `started` marker fails "a failing rung's exit code passes through"
  (exit 2 instead of 5).
- [x] `shellcheck` 0.12.0 on `scripts/wsl-gate.sh scripts/harness-check.sh tests/run.sh` — clean
  (again after the rebase).
- [x] `bash tests/script-conventions.sh` ok; `bash scripts/harness-check.sh` passed;
  `TESTS_ONLY="wsl_gate_copy_and_exit_codes manifest_script_not_shipped script_conventions"` 3 of 3.
- [x] `bash scripts/wsl-gate.sh` real run (AC4): exit 0, 23 s, passed with 13 skipped.
- [x] `bash scripts/validate.sh quick` in Git Bash: exit 0, 450 s, passed with 4 skipped.
- [x] Rework red-before: the extended case fails "a staged rename deletes its old
  path in the copy" without `--no-renames` (copy had `before.mv` and `after.mv`);
  with `--no-renames` only, it fails "mktemp fails" (exit 1, no output). Both green
  after the fix.
- [x] Rework reruns: shellcheck 0.12.0 clean (`scripts/wsl-gate.sh tests/run.sh`);
  script-conventions ok; harness-check passed; `TESTS_ONLY="wsl_gate_copy_and_exit_codes
  manifest_script_not_shipped"` 2 of 2; real `bash scripts/wsl-gate.sh` exit 0, 22 s,
  164 passed, 12 n/a, passed with 13 skipped. Git Bash full suite not rerun (handles).

## Deviations

None.

## Notes

- 2026-12-25: worktree created with `scripts/story-worktree.sh start US-068` from
  origin/main `677d5f2` (the packet, rebased on another session's `eefc782`).
  Status `todo → in_progress`.
- 2026-12-25: WSL does not start (`Wsl/Service/CreateInstance/CreateVm/HCS/0x800705aa`,
  insufficient system resources) with the System process at about 1.89M handles.
  The real run of AC4 waits for the human's reboot; a reboot is the human's action.
- 2026-12-25: a stub `wsl.exe` that execs locally in Git Bash inherits
  `MSYS_NO_PATHCONV=1`, so the native `git.exe` inside got `/tmp/...` unconverted and
  could not find the bundle. The stub unsets it; real WSL is not affected.
- 2026-12-25: the msys `/tmp` holds about 33,000 leftover entries; reported to the
  session working on US-063, which looks into it.

- 2026-12-25: taken over by the Phase 16/17 orchestrator session on the user's
  request, 2026-12-25; the earlier session ("multi-harness") is no longer running.
- 2026-12-25: rebased onto main `c12e16b`. Conflict only in `docs/TEST_MATRIX.md`
  (append-style; kept both sides). `tests/run.sh`, `scripts/harness-check.sh` and
  `docs/ROADMAP.md` merged on their own; ALL_CASES keeps every main case plus
  `wsl_gate_copy_and_exit_codes`. Main now wants `CDPATH='' cd --`: the script's
  `cd "$root"` and the inner `cd "$work/repo"` now use it (folded into the rebased
  commit). harness-check (US-082) now rejects this repo's story IDs in shipped
  files: the `local_only_scripts` comment drops "(US-068)". Exec bit set on the
  script, like the other `.sh` files.
- 2026-12-25: WSL started this time with the System process at about 2.81M handles
  (it refused at 1.89M earlier), so the HCS 0x800705aa failure is not a fixed
  handle threshold. WSL Debian has no shellcheck and no tree-sitter-language-pack:
  the WSL rung does not lint and skips the scout cases. Decision: record that as is;
  installing tools in the maintainer's distro is the human's call.

### harness-supervise (2026-12-25, fresh agent, range e00362b..fee2c6e)

**Verified (L0–L2):**

- Declared Files: `git diff --name-only e00362b..HEAD` touches 7 files, all in
  `## Declared Files` (`docs/GARDEN_LEDGER.md` declared, untouched until this pass).
  The exec bit (`fee2c6e`, mode 100644 → 100755) and the `local_only_scripts`
  comment are on `scripts/wsl-gate.sh` and `scripts/harness-check.sh`, both declared.
- Deviations: `None.`
- Nothing shipped changed: no diff in `scripts/install-harness.sh` (manifest),
  `scripts/validate.sh`, `.harness/quick` or `.claude/skills/`. The `harness-check.sh`
  change is one `local_only_scripts` entry, inside the block that runs only where
  `scripts/install-harness.sh` exists. No `US-<n>` in shipped files: the only one
  added is in the local-only `scripts/wsl-gate.sh:10`, and `harness-check` passes.
- Reruns: shellcheck 0.12.0 on `scripts/wsl-gate.sh scripts/harness-check.sh
  tests/run.sh` clean; `bash scripts/harness-check.sh` passed (84 packets);
  `bash tests/script-conventions.sh` ok; `TESTS_ONLY="wsl_gate_copy_and_exit_codes
  manifest_script_not_shipped" bash tests/run.sh` 2 of 2 passed.
- Real `bash scripts/wsl-gate.sh`: exit 0, 22 s, System handles 2,851,896 →
  2,852,416 (+520, including two PowerShell reads), `164 case(s) passed, 12 not
  applicable`, `=== validate:quick passed with 13 skipped check(s) ===`, `skip:
  shellcheck not installed`. Matches the recorded run.
- Git Bash `validate.sh quick` not rerun (the machine's System process is at about
  2.85M handles); the recorded run is specific (exit, wall time, handle counts,
  final line, case counts) and accepted as is.
- AC2 / the never-a-pass invariant, by code path: a missing `wsl.exe`, no work
  tree, or a failed bundle/tar call `not_run` (exit 2, cause, Git Bash command).
  After `wsl.exe`, exit is its code only when `$xfer/started` exists, which the
  inner script touches just before `validate.sh`; otherwise exit 2. `PIPESTATUS[0]`
  is read in the `||` of the same pipeline, so it is `wsl.exe`'s code. No path
  exits 0 without the rung having started.
- AC3: the case drives stub `wsl.exe`/`wslpath` from `PATH`, no real WSL; it
  covers modified, staged, untracked, deleted and ignored files, exit 5 and 0,
  removal of the copy, and a failing `wsl.exe` → exit 2 with the message.
- AC1 `WSL_GATE_KEEP=1` (not in the case) tried with the stubs: prints `keeping
  the copy at …/repo`.
- AC4, AC5: `local_only_scripts` entry with its reason; TEST_MATRIX row; ROADMAP
  Working Note says when to use WSL and when Git Bash is still needed.

**Needs your decision:**

- Wrong (AC1: "a copy holding HEAD's history plus the working tree's staged,
  unstaged, deleted … changes"): a staged rename leaves its old path in the copy.
  `scripts/wsl-gate.sh:54,56` use `--diff-filter=d`/`D` with rename detection on,
  so `git mv old new` lists only `new`. Reproduced with the case's stubs: the copy
  held `old` and `new`, the header said `0 deleted`, exit 0. A rung could pass or
  fail on a tree that is not the working tree. Fix: `git diff --no-renames` on both
  lines, plus a staged `git mv` in the case. Medium. `rename-hides-deletion`
- Low: before `wsl.exe` runs, a failing `mktemp`, `git diff`, `git ls-files` or
  `cat` exits through `set -e` with its own code and no message, not 2 with a
  cause. Never a pass, so the invariant holds; the "2 when the copy failed" header
  comment (`scripts/wsl-gate.sh:25-27`) is not quite true. No ledger row (same
  class as `silent-exit-under-pipefail`, not hit in practice).
- Missing or partial: none besides the rename above.
- Not asked for: none.
- L3: none. The `harness-check.sh` change only lists a repo-local script; no
  validation requirement is removed or weakened, and the Git Bash run stays the
  final gate per the ROADMAP note.

### Rework (2026-12-25)

- Status `human_review → rework`: the orchestrator decided to fix both supervise
  findings now.
- Fix 1: `--no-renames` on both `git diff` calls that build the overlay and the
  deletion list. Fix 2: `mktemp`, both `git diff`, `git ls-files` and `cat` call
  `not_run` on failure (exit 2, cause, Git Bash command). `wsl-gate.sh` is not in
  `GATE_MESSAGES`, so the message trace does not read it; the new `mktemp` message
  is printed by the case anyway, the other three are not (git cannot be made to
  fail there without a stub git).
- Case: a staged `git mv before.mv after.mv` and a stub `mktemp` that exits 1
  (`WG_PATH_PREFIX` puts it before the stubs).
- The kept copy `/tmp/tmp.r9VGdfYIaM` from the supervise `WSL_GATE_KEEP` trial no
  longer exists, in msys `/tmp` or WSL `/tmp`; nothing to remove.
- Status `rework → human_review`.

## Confusions

None.
- Close-out 2026-12-25, decided by the orchestrator (takeover on the user's request): status `done` after the independent supervise pass and the rework (staged rename, exit 2 on a failed copy). Real WSL run green after the rework; Git Bash quick green before it (450 s); Linux CI on the push.
