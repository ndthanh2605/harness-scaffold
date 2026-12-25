# US-078 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-078-fallback-cases.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-078-fallback-cases`

## Plan

- [x] 1. Read the backlog item and the US-063 throwaway scenarios.
- [x] 2. Add `install_precopy_tar_fails` (failing tar stub) and
      `install_update_hash_object_fails` (git stub failing `hash-object --no-filters`).
- [x] 3. Add `harness_check_linked_epics` (link over `docs/stories/epics`).
- [x] 4. Add `story_worktree_remove_mount_fallback` (`/proc` hidden in a user mount
      namespace, `mount` stub); move the `mount` message to `POSIX_ONLY_MESSAGES`.
- [x] 5. Trace `harness-doctor.sh`: `GATE_MESSAGES`, the trace hook's file list,
      `UNTESTED_MESSAGES` entries, `doctor_drift_cannot_run`.
- [ ] 6. Run the five cases and a full traced run (deferred to the final pass).

## Acceptance Criteria

- [x] AC1 tar fallback case (written, not run)
- [x] AC2 `load_same_as_source` early-return case (written, not run)
- [x] AC3 linked-epics case (written, not run)
- [x] AC4 mount fallback case, POSIX-only message entry (written, not run)
- [x] AC5 doctor in the message trace (written, not run)

## Validation

- [ ] `TESTS_ONLY="install_precopy_tar_fails install_update_hash_object_fails harness_check_linked_epics story_worktree_remove_mount_fallback doctor_drift_cannot_run" bash tests/run.sh`
  — verification deferred to the final pass (speed mode)
- [ ] `bash scripts/validate.sh quick` (full run, message trace, shellcheck) — deferred to the final pass

## Deviations

### D1 — Worktree created directly, not by story-worktree.sh  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-078` creates the worktree.
- Actual / proposed: `git worktree add -b story/US-078-fallback-cases ../harness-scaffold.worktrees/US-078-fallback-cases main`.
- Crosses invariant: the git-worktree skill contract (start through the script).
- Why: the packet is not on origin before the work, so `story-worktree.sh start` refuses.
- Resolution: ratified by the orchestrator, 2026-12-25.

## Notes

- 2026-12-25: decisions.
  - Tests only; no shipped script changed (US-075 rewrites packet listing in
    `harness-check.sh`, `harness-doctor.sh`, `story-worktree.sh` in parallel). The
    linked-epics case checks behaviour (a packet behind the link is checked), so
    it should hold after US-075.
  - Fallback told apart from the main path: tar and git stubs log their call; the
    mount case's refusal can only come from the stub's table (nothing is mounted
    for real); the linked epic packet is only found by the branch.
  - Mount case: an empty folder is bind-mounted over `/proc` inside `unshare -Urm`
    (the same namespace CI already enables for `story_worktree_remove_mount_point`),
    so `[ -r /proc/self/mountinfo ]` is false. n/a on Windows; on Linux it must
    run, and its n/a reason for a missing `unshare` matches the existing mount case.
  - "could not list the mount points with mount" (two lines) moves from
    `UNTESTED_MESSAGES` to `POSIX_ONLY_MESSAGES`: the case prints it off Windows only.
  - Doctor untested lines: the `--help` heredoc line starting with "problem ", the
    `ROOT` cd/pwd failures, and `cannot enter --source` (needs a folder without
    search access).
  - Stub scripts are written with quoted heredocs, so no `$` sits in single quotes
    (SC2016); the `bash -c '...'` form copies the existing mount case.
- Unverified risks for the final pass: whether bind-mounting over `/proc` works in
  the CI user namespace and git runs without `/proc`; whether
  `tree_sums` of the tar-fallback install matches on Windows (mode is not part of it,
  the exec bit is checked apart).
- Speed mode: no test, shellcheck or validate run in this story.

## Confusions

- 2026-12-25: landed on main by the orchestrator; deferred verification ran in the final `validate.sh quick` pass; packet set to done.
