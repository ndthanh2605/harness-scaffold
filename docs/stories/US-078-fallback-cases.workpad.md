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

## Backfill review (2026-12-25)

Independent post-landing review (`harness-supervise` rubric) of 8838e29 (parent
c35bf00) and the fix 091d101, on main 091d101. Not the author's session.

- Declared Files: 8838e29 touches `tests/run.sh`, `docs/TEST_MATRIX.md`, the packet
  and the workpad; 091d101 only `tests/run.sh`. All declared; no file under
  `scripts/` or `.harness/` changed (invariant holds).
- Deviations: D1 is `ratified`.
- Green: CI run 51755017293 (Linux, 091d101) prints `ok:` for all five cases,
  including `story_worktree_remove_mount_fallback`. The CI step fails on any `n/a:`
  outside its junction allowlist, so the mount case cannot go n/a silently on Linux.

### Red-before by mutation

Throwaway detached worktree `../harness-scaffold.worktrees/backfill-C-red` at main,
four mutations, each confined to the fallback branch (the main path is unchanged):

- M1 `scripts/install-harness.sh:275` (`copy_file`): `if [ "$PRECOPIED" -eq 0 ]` →
  `if false` (the tar fallback copies nothing).
- M2 `scripts/install-harness.sh:372` (`load_same_as_source`): the early return on a
  short hash list instead marks every pair as same.
- M3 `scripts/list-packets.sh:85`: skip `docs/stories/epics/*` when
  `docs/stories/epics` is a link (a listing that does not follow a linked folder).
- M4 `scripts/harness-doctor.sh:199`: `|| die "the drift check could not run: ..."` →
  `|| true`.

`TESTS_JOBS=1 TESTS_ONLY="install_precopy_tar_fails install_update_hash_object_fails harness_check_linked_epics doctor_drift_cannot_run story_worktree_remove_mount_fallback" bash tests/run.sh`:

```
FAIL: install_precopy_tar_fails: install-harness.sh --yes (tar fails): scripts/validate.sh lost its exec bit
FAIL: install_update_hash_object_fails: install-harness.sh --update --dry-run (git hash-object fails): expected output containing 'update   scripts/validate.sh (backup first)', got: retired  .claude/skills/old/SKILL.md retired  docs/old.md retired  docs/older.md
FAIL: harness_check_linked_epics: harness-check (docs/stories/epics is a link): expected output containing 'docs/stories/epics/E01-demo/US-901-demo.md: missing '## Status'', got: ...
FAIL: doctor_drift_cannot_run: harness-doctor.sh --source (its installer fails): expected exit 2, got 0; output: harness-doctor: no problems found.
n/a: story_worktree_remove_mount_fallback: Windows has no /proc/self/mountinfo (refuse_mounts returns at once there)
tests/run.sh: 4 of 5 case(s) failed.
```

Each case fails on its own mutation. The mutations were reverted
(`git checkout -- scripts`, clean `git status`) and the worktree removed. Green on
the unmutated tree is CI run 51755017293 and the local final quick pass.

### `harness_check_linked_epics` after US-075

US-075 (01f100f) removed harness-check's own linked-epics path; packets now come
from `scripts/list-packets.sh`, whose glob follows a linked folder by contract
(`scripts/list-packets.sh:16-17`). The case still guards that contract end to end
through `harness-check.sh` (M3 is caught), so it is meaningful; only its comment and
the story's wording are stale (F2).

### `story_worktree_remove_mount_fallback` (read, not run: Linux only)

Reviewed by reading `tests/run.sh:5273-5306` against `scripts/story-worktree.sh:417-438`
(`set -euo pipefail` at `:40`). The three sub-runs reach the three outcomes of the
`mount` branch: a table line naming a path inside the worktree (with a space, so the
sed parse is exercised), `mount` exit 1 (caught by `pipefail` at `:427`), and empty
output (`:428`). An empty folder bound over `/proc` makes `[ -r /proc/self/mountinfo ]`
false; 091d101 links `self/fd` back to the real procfs so the process substitution at
`scripts/story-worktree.sh:169` works. Running it on this Windows machine would need
WSL (or any Linux with unprivileged user namespaces); it was not run here because the
machine limits forbid starting WSL. CI covers it.

Findings:

- F1 should-fix — `docs/TEST_MATRIX.md:99` and `docs/stories/US-078-fallback-cases.md:125-130`
  say "red-before not run" / "not run here", and the matrix says the final
  `validate.sh quick` pass verified the row. That local pass ran on Windows, where the
  mount case is n/a; on Linux the case first failed (CI run 51754730515 on 8b41184:
  `/dev/fd/63: No such file or directory`, plus the message trace for
  `scripts/story-worktree.sh:427-428`) and passed only after 091d101. Scenario: a
  reader takes the row as proof that all five cases were green when the story closed.
  Fix: cite the mutation results above and CI run 51755017293 instead.
  Recommendation: fix now (docs only).
- F2 nit — `tests/run.sh:5250-5251` comment ("find does not enter a linked
  docs/stories/epics, so harness-check lists the epic packets behind the link apart")
  describes the code US-075 removed; so do `docs/stories/US-078-fallback-cases.md:23`
  and `docs/TEST_MATRIX.md:99` ("the linked-epics branch of `harness-check.sh`").
  Scenario: a maintainer looks for that branch, does not find it, and deletes the case
  as dead. Fix: say the case checks that a linked `docs/stories/epics` is followed
  (`scripts/list-packets.sh:16-17`). Recommendation: backlog (fold into the next
  tests/run.sh touch).
- F3 nit — `story_worktree_remove_mount_fallback` (`tests/run.sh:5273`) has only
  refusal sub-runs; no sub-run shows the `mount` branch letting `remove` proceed when
  every listed mount point is outside the worktree. Scenario: a regression that makes
  the branch refuse whenever it parses a line naming the worktree's parent would still
  pass. Recommendation: backlog, low priority.
- F4 nit — the workpad's Plan step 6 and both `## Validation` boxes are still
  unticked although the final pass ran. Recommendation: accept (history), or tick with
  the CI run when F1 is fixed.

### Decisions

- F1 — decided by the orchestrator: fix now; `## Evidence` and the matrix row cite the mutation results, CI run 51754730515 (red) and CI run 51755017293 (green after 091d101).
- F2 — decided by the orchestrator: fix now; the `harness_check_linked_epics` comment and the matrix row say the case checks that a linked `docs/stories/epics` is followed.
- F3 — decided by the orchestrator: backlog ("Small Edges Left by the Phase 14–15 Backfill Review").
