# US-091 Slow Story Worktree Cases

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (one shipped script, story-worktree.sh, refactored with no change in what it prints, exits with or writes; test case bodies)

## Blocked By

None.

## Product Contract

Phase 20 (second pass toward the 2m00s `validate.sh quick` gate on Git Bash):
the slowest story-worktree cases (`story_worktree_blocked_by_format` took 114 s
on Git Bash under load) and the `story-worktree.sh` runs they drive create
fewer processes. `story-worktree.sh` keeps every message, exit code and file it
writes; no assertion of the suite is dropped or weakened.

## Relevant Product Docs

- `docs/ROADMAP.md` → Phase 20
- `scripts/README.md` (shell conventions, bash 3.2)

## Acceptance Criteria

- AC1: `story-worktree.sh` reads origin's refs with one `git for-each-ref`
  after the fetch, in place of `symbolic-ref` (twice on `start`),
  `rev-parse --verify` and `rev-parse --symbolic-full-name`; where that answer
  could differ from git's own (a ref outside `refs/remotes/origin/` that a short
  `origin/<x>` could mean, an `origin/HEAD` that is unset, dangling or points
  elsewhere, an annotated tag) it asks git name by name as before.
- AC2: `start` reads the status of every `## Blocked By` blocker with one
  `git cat-file --batch` and one awk (was: a subshell, a `git show` and an awk
  per blocker); blockers that have no packet or several are refused with the
  same message; when that read fails it reads blocker by blocker as before.
- AC3: `remove` takes the branch tip from `find_branch`'s `for-each-ref`, and
  the worktree's top folder, git folder and `MERGE_AUTOSTASH` from one
  `rev-parse` (each asked on its own again when that one fails).
- AC4: The case bodies of `story_worktree_blocked_by_format` (24 pushes → 1),
  `story_worktree_blocked_by_ids` (7 → 3) and
  `story_worktree_top_level_shared_id` (3 → 2) push fewer commits by giving
  each probed state a packet of its own; `story_worktree_remove_scan_fails`
  and `story_worktree_remove_checks_first` lose processes of their own. Every
  assertion is kept (workpad lists where each went).
- AC5: New fallbacks are covered: `story_worktree_start_origin_head` (annotated
  tag, shadowing local branch) and `story_worktree_blocked_by_ids` (cat-file
  fails; cat-file and a blocker's `git show` fail); those cases pass with the
  old and the new script.
- AC6: Process creations drop, measured with strace in WSL (workpad); full
  `bash tests/run.sh` green in WSL; shellcheck, `tests/script-conventions.sh`
  and `scripts/harness-check.sh` pass.

## Design Notes

- No new script, option or output. `find_packet` becomes `lookup_packet`
  (sets `FP_ERR`, returns 1) plus a wrapper that fails with it, so blockers are
  looked up in-process.
- The batched status read counts each object's bytes in awk under `LC_ALL=C`.

## Invariants & Flex

- `[INVARIANT]` story-worktree.sh output text, exit codes, files and git
  state written; bash 3.2 compatibility.
- `[INVARIANT]` No assertion dropped or weakened.
- `[FLEX]` Internal helpers of story-worktree.sh; packet IDs used inside the
  rewritten case bodies.

## Declared Files

```files
scripts/story-worktree.sh
tests/run.sh
docs/stories/US-091-slow-story-worktree-cases.md
docs/stories/US-091-slow-story-worktree-cases.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | full `bash tests/run.sh` in WSL green; changed cases pass with the old and the new script; strace count before/after |
| E2E | n/a |
| Platform | orchestrator's Git Bash `validate.sh quick` timing |
| Release | n/a |
| Model/Property | Optional unless the story owns a state machine, protocol, or invariant that example tests cannot cover: a property test or a model check (TLA+, Lean) |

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

- Requests to US-092 (helpers/fixtures, not changed here): see workpad Notes.

## Workpad

Execution state lives in `docs/stories/US-091-slow-story-worktree-cases.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- WSL strace: the eight target cases 5,655 → 4,271 process creations; full suite 23,189 → 21,619 (workpad).
- WSL full `bash tests/run.sh`: 167 passed, 12 n/a. Git Bash `validate.sh quick` on a039c5c (orchestrator, 2026-12-26, all three Phase 20 stories landed): exit 0, 226 s wall (269 s after Phase 19, 394 s before it), 175 passed / 4 n/a, System handles +17,876.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-091-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
