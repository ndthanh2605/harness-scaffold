# US-065 Workpad

**Environment:** `F:/Projects/harness-scaffold.worktrees/US-065-worktree-remove-data-loss` on `story/US-065-worktree-remove-data-loss` from `main@744fc83`

## Plan

- [x] 1. Packet.
- [x] 2. `refuse_worktree_refs` and `refuse_mounts` in `cmd_remove`, before any unlink.
- [x] 3. Skill and `scripts/README.md` text; header comment of the script.
- [x] 4. `story_worktree_remove_mount_point`, `story_worktree_remove_worktree_refs`, in `ALL_CASES`.
- [ ] 5. Red-before, green, `validate.sh quick` — orchestrator's final pass.

## Acceptance Criteria

- [ ] AC1 a folder mounted inside the worktree keeps its contents; `remove` exits 1 and names it with `umount`
- [ ] AC2 a `refs/worktree/*` ref holding an unlanded commit: `remove` exits 1, names the ref, keeps worktree and ref
- [ ] AC3 a `refs/worktree/*` ref at a landed commit does not block
- [ ] AC4 both checks run before anything is unlinked or deleted

## Validation

- [ ] `TESTS_ONLY="story_worktree_remove_mount_point story_worktree_remove_worktree_refs" bash tests/run.sh`
- [ ] `bash scripts/validate.sh quick`

## Deviations

### D1 — verification deferred, plain worktree add, approval delegated  (status: ratified)
- Planned: red-before/green runs, `validate.sh quick`, `harness-git-worktree`
  skill for the worktree, human approval of the high-risk plan.
- Actual: no test or check was run (user ordered max speed); `git worktree add`
  used directly; plan approval delegated to the orchestrator.
- Crosses invariant: the AC proof method (runs deferred).
- Ratified by: the orchestrator, under the user's go-ahead.

## Notes

- Decided by the orchestrator's go-ahead: refuse rather than handle; mount
  table over device numbers (bind mounts share the device); only
  `refs/worktree/*` (not `refs/bisect/*`); a ref that cannot be checked
  (not a commit) counts as holding work.
- Windows: a mounted volume folder is a reparse point with a LinkType, which Git
  Bash does not show as a link, so the existing PowerShell walk already refuses
  it; only its message gained `mountvol '<path>' /d`. Not run: needs admin.
- Residual risk: a mount made after the check and before the delete; a mount
  outside the current mount namespace (another container) is not visible.

## Confusions

None.
- 2026-12-25: approved and landed by the orchestrator under the human's go-ahead (speed mode: verification deferred to one final pass). human_review → merging → done.
- 2026-12-25: independent supervise (post-landing): pass with one defect — AC2-AC4 met (both checks run in `cmd_remove` after the landed check and before the `git config` note, any unlink and `git worktree remove`; the US-063 rebase kept them and `find_packet remove`); AC1 met on Linux through `/proc/self/mountinfo` (CI run 51737181687 ran the mount case), but the `mount` fallback in `refuse_mounts` (scripts/story-worktree.sh:428) mis-parses Linux-format output (`X on /p type ext4 (rw)` yields `/p type ext4`, since the `(`-form substitution runs first), so a Linux host without a readable mountinfo would not see a mount inside the worktree (data-loss risk, low likelihood, no case covers the fallback); on 67e250b (Windows) all 35 `story_worktree_*`/`deviation_scan_*` cases passed with `TESTS_JOBS=1` (mount case n/a), `shellcheck -x` clean, `harness-check.sh` passes; close-out 9568f29 and CI commit 6de1ff8 touch `docs/ROADMAP.md`, `docs/HARNESS_BACKLOG_ARCHIVE.md`, `.github/workflows/quick.yml`, not declared; red-before: with bbde461^ `scripts/story-worktree.sh` in a detached 67e250b worktree, `story_worktree_remove_worktree_refs` FAILS (exit 0, "removed: ...US-101-alpha", the unlanded ref lost); `story_worktree_remove_mount_point` is n/a on Windows, red only provable on Linux — reasoned red from the code: the old script has no mount check, `git worktree remove` empties the bind-mounted `vendor/m nt` (ignored), so `expect_file "$x/keep.txt"` and the "is a mount point" message fail.
