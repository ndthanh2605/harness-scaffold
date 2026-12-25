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

## Confusions

None.
