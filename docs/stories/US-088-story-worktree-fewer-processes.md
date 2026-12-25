# US-088 Story Worktree Fewer Processes

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (two shipped scripts, behaviour-preserving; one appended test case)

## Blocked By

None

## Product Contract

`scripts/story-worktree.sh` and `scripts/list-packets.sh` create fewer
processes per run, toward the 2m00s quick gate kept by the human (ROADMAP Phase
19). Their observable behaviour does not change: the same output text, exit
codes, files and git state, for every command and argument. `list-packets.sh`
keeps its standalone interface (`bash scripts/list-packets.sh [--ref <rev>]
[--workpads | --all]`), so `harness-check.sh`, `harness-doctor.sh`,
`deviations.sh` and `.harness/deviation-scan` need no edit.

## Relevant Product Docs

- `docs/ROADMAP.md` → Phase 19
- `scripts/README.md` (shell conventions, bash 3.2; the `list-packets.sh` entry)
- `docs/stories/US-063-fewer-processes-shipped-scripts.md` (earlier cuts)

## Acceptance Criteria

- AC1: `list-packets.sh` can be sourced: it then only defines `lp_keep` and
  `list_packets_ref` (the `--ref` listing into `LP_LIST`) and returns; run as a
  script it prints the same lines and exits with the same codes as before
  (working tree, `--ref`, `--workpads`, `--all`, `-h`, wrong usage, an
  unreadable ref). The working-tree listing sorts a here-string, not a pipe
  from the loop.
- AC2: `story-worktree.sh` sources the lister when it defines
  `list_packets_ref` and runs it as a script otherwise (an older copy, or none:
  the "could not list" refusal is unchanged), and lists the packets on MAIN
  once per run, not once more per blocker.
- AC3: `story-worktree.sh` asks git only where an answer is needed and once:
  the caller's top folder only in `remove` with a worktree, origin only in
  `resolve_main`, the git folder once per `remove`, the story branches once
  (`for-each-ref` also answers `start`'s "does the branch exist"), and single
  commands in `$( )` without the extra fork (`exec`, no `|| true` inside, no
  `<( )` or pipe where a variable does); `ls -A`, `sed` and `grep` over values
  already read are done in bash.
- AC4: Process creations of the story-worktree and lister cases drop, measured
  with strace in WSL with the same method before and after (workpad).
- AC5: No proof dropped: the full suite is green in WSL with the message trace;
  a new case `story_worktree_remove_git_dir_entries` covers the rewritten
  `ls -A` paths that had none, and passes against the old and the new scripts.
- AC6: shellcheck and `tests/script-conventions.sh` are clean (bash 3.2 claim
  kept); `scripts/harness-check.sh` passes.

## Design Notes

- Commands: `story-worktree.sh start|path|remove`, `list-packets.sh`.
- Domain rules: kept exactly. Calls whose merged form could answer differently
  in an edge case stay separate: the two `symbolic-ref` reads of origin/HEAD
  (short and full name; a dangling origin/HEAD and ambiguous short names), the
  `rev-parse --verify` of each main candidate and the `--symbolic-full-name`
  check, `git fetch` and `git ls-remote` (two different answers from the
  remote).

## Invariants & Flex

- `[INVARIANT]` Output text, exit codes, files written and git state of both
  scripts, for every input.
- `[INVARIANT]` The standalone interface of `list-packets.sh` and its callers
  unchanged.
- `[INVARIANT]` bash 3.2 syntax in both scripts.
- `[FLEX]` Internal function names, caching, where a git call is made.

## Declared Files

```files
scripts/story-worktree.sh
scripts/list-packets.sh
tests/run.sh
docs/TEST_MATRIX.md
docs/stories/US-088-story-worktree-fewer-processes.md
docs/stories/US-088-story-worktree-fewer-processes.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | `TESTS_ONLY` story-worktree and lister cases, then the full `bash tests/run.sh`, in WSL; old-vs-new output of `list-packets.sh` for each argument form |
| E2E | n/a |
| Platform | strace process counts before/after in WSL; the orchestrator's Git Bash `validate.sh quick` |
| Release | `scripts/validate.sh quick` (orchestrator, final run) |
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

None beyond the two scripts. Not done (behaviour would change): skipping git's
auto-maintenance after `git fetch` (`--no-auto-maintenance` would cut two
processes per fetch).

## Workpad

Execution state lives in `docs/stories/US-088-story-worktree-fewer-processes.workpad.md`.

## Evidence

See the workpad `## Validation` and `## Notes` (WSL counts, suite results);
Git Bash `validate.sh quick` on eb0bd18 (orchestrator, 2026-12-26, all four Phase 19 stories landed): exit 0, 269 s wall (394 s before), 175 passed / 4 n/a.
