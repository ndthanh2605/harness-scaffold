# US-078 Cases for the Untested Fallback Paths

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None.

## Product Contract

Some fallback branches print what their main path prints, so no case could tell
them apart, and they were proved only by throwaway scenarios in the US-063
workpad: the tar fallback of `precopy_new_files` and the early return of
`load_same_as_source` in `install-harness.sh`, the linked-epics branch of
`harness-check.sh`, and the `mount` fallback of `refuse_mounts` in
`story-worktree.sh`. `harness-doctor.sh` was not in the message trace, so its
messages were unchecked. After this story each branch has a committed case that
forces it, and the doctor's `die` and `problem` lines are traced. Backlog:
"Untested Fallback Paths and Messages After US-063 and US-072".

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` ("Untested Fallback Paths and Messages After US-063 and US-072")
- `docs/stories/US-063-fewer-processes-shipped-scripts.workpad.md` (the throwaway scenarios)

## Acceptance Criteria

- AC1: case `install_precopy_tar_fails` runs a local install with a `tar` on PATH
  that always fails; the stub is called, and the install's counts, files and exec
  bits equal those of an install with a working tar.
- AC2: case `install_update_hash_object_fails` runs `--update --dry-run` with a
  `git` on PATH whose `hash-object --no-filters` fails; the stub is called, an
  unchanged file is `already current`, a changed one is updated, and the output
  equals a run with a working git.
- AC3: case `harness_check_linked_epics` links `docs/stories/epics` (a symlink, a
  junction on Windows); `harness-check.sh` reports a packet behind the link and a
  root packet.
- AC4: case `story_worktree_remove_mount_fallback` hides `/proc` in a user mount
  namespace and puts a `mount` on PATH: a mount point only that table names stops
  `remove`, and a `mount` that fails or prints nothing stops it with "could not
  list the mount points with mount". n/a on Windows; that message moves from
  `UNTESTED_MESSAGES` to `POSIX_ONLY_MESSAGES`.
- AC5: `scripts/harness-doctor.sh:die|problem` is in `GATE_MESSAGES` and the trace
  hook traces `harness-doctor.sh`; case `doctor_drift_cannot_run` prints the drift
  check's `die`; the lines no case can reach are in `UNTESTED_MESSAGES` with the
  reason.

## Design Notes

- Each case tells its fallback from the main path by a stub on PATH that logs its
  call (tar, git) or by a fact only the fallback sees (a link that `find` does not
  enter, a mount table that only the `mount` stub prints), then compares the
  result with the main path where both can run.
- Tests only: no shipped script changes. `harness-check.sh`, `harness-doctor.sh`
  and `story-worktree.sh` are rewritten for packet listing by US-075 in parallel;
  the cases check behaviour, not how packets are found.
- The doctor's `--help` heredoc has a line that starts with "problem ", which the
  trace pattern takes for a message; it is listed as untested with that reason.

## Invariants & Flex

- `[INVARIANT]` No file under `scripts/` or `.harness/` changes.
- `[INVARIANT]` The diff to `tests/run.sh` is additive: new cases appended to
  `ALL_CASES`, new message-list entries.
- `[FLEX]` Case names and the stubs' shape.

## Declared Files

```files
tests/run.sh
docs/stories/US-078-fallback-cases.md
docs/stories/US-078-fallback-cases.workpad.md
docs/TEST_MATRIX.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | the five new cases pass; a full `tests/run.sh` has a clean message trace |
| E2E | `bash scripts/validate.sh quick` |
| Platform | Git Bash (mount case n/a) and Linux CI (mount case runs) |
| Release | n/a |
| Model/Property | n/a |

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

- Made: one case per fallback branch named in the backlog item; `harness-doctor.sh`
  in the message trace.
- Learned: a heredoc line that starts with a message function's name is read as a
  message by the trace pattern.
- Proposed: none.

## Workpad

Execution state lives in `docs/stories/US-078-fallback-cases.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Cases `install_precopy_tar_fails`, `install_update_hash_object_fails`,
  `harness_check_linked_epics`, `story_worktree_remove_mount_fallback` and
  `doctor_drift_cannot_run` written in `tests/run.sh` and listed in `ALL_CASES`;
  not run in the authoring session (speed mode).
- Red-before by mutation (post-landing review): one mutation per fallback branch;
  each of the four cases that run on Windows fails on its own mutation (4 of 5;
  the mount case is n/a on Windows).
- The mount case first failed on Linux (CI run 51754730515, `/dev/fd/63: No such
  file or directory`) and passed after 091d101 (CI run 51755017293, all five `ok:`).
- Details: `docs/stories/US-078-fallback-cases.workpad.md` → `## Backfill review (2026-12-25)`.
