# US-085 Quick Gate Test Cuts

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (test suite only; no shipped script changes)

## Blocked By

- US-068 (the WSL rung used to iterate)

## Product Contract

`tests/run.sh` makes the same assertions with fewer processes, so the quick gate
moves toward the 2m00s target of US-027 (backlog: "Quick Gate Is Still Over 2m00s
After the Shipped-Script Cuts"). Test side only: no shipped script changes
behaviour. If 2m00s stays out of reach, the target stays as it is: whether it
changes is the human's decision (a removed validation requirement is a hard gate).

## Relevant Product Docs

- `docs/HARNESS.md` → `## Validation Ladder` (the quick rung runs `tests/run.sh`)
- `docs/stories/US-054-quick-gate-speed-again.md`, `docs/stories/US-063-fewer-processes-shipped-scripts.md` (earlier cuts and their measurements)

## Acceptance Criteria

- AC1: A run that selects more than one case builds templates of the costliest
  fixtures once, in the background, with the same functions the cases call:
  `mk_wt_repo`, `mk_started_repo`, `mk_update_repos`, and a new
  `mk_installed_repo` (a repo holding a plain slim install, committed) for the
  scout install cases. A case that needs one waits for its build to end without
  a process, copies it and rewrites the copied paths; where there is no template
  (a run of one case, or a build that failed) the case builds its own fixture as
  before.
- AC2: Cases that proved the same thing twice do it once, and no assertion is
  dropped: each moved proof is listed in the workpad with where it now lives.
- AC3: No shipped script changes: the diff touches `tests/run.sh` and this
  story's docs only.
- AC4: The suite is green in WSL (`scripts/wsl-gate.sh`, message trace
  included) and in Git Bash for the touched Windows cases; WSL before/after is
  recorded. The orchestrator's single Git Bash `validate.sh quick` run is the
  measurement against 2m00s; the gap, if any, is recorded and the target
  decision is left open for the human.
- AC5: shellcheck 0.12.0 is clean on `tests/run.sh`; `docs/TEST_MATRIX.md` has a
  row.

## Design Notes

- Wait without a process: each template's build runs in a process
  substitution held open by the driver (`exec {TPL_FD_x}< <(tpl_build x)`); a
  case's `read -u` on that fd returns at EOF, when the build ends. The started
  template waits on the wt one and copies it.
- Copies keep `$d`, `$d.origin`, `$d.wt` as siblings directly under `$WORK`
  (`unlink_all` and the junction cases rely on that). The old folder name is
  replaced by the new one in `.git/config`, `.git/worktrees/*/gitdir` and the
  worktree's `.git` file, with builtins; git writes POSIX, Windows and 8.3
  forms, and the folder name is in each.
- The update template's harness repo is repacked, so a copy moves two pack
  files instead of hundreds of loose objects (a copy cost 1.3 s on Git Bash
  before).

## Invariants & Flex

Mark load-bearing decisions so an implementer — especially a fast/weak model in
auto-accept — knows what must not change. See `docs/HARNESS.md` →
`### Plan Deviation Protocol`.

- `[INVARIANT]` Every assertion the suite made before is still made in a full
  run; the message trace stays clean.
- `[INVARIANT]` No shipped script changes; the 2m00s target is not changed here.
- `[FLEX]` Template mechanics, which fixtures get a template, case scheduling
  order.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

The complete list of files this story may create or modify. Adding a file not
listed here is a deviation when it crosses an `[INVARIANT]` — log it in the
workpad `## Deviations`. In a harness-only repo this lists the docs, skills, and
templates the story touches; once a project adds implementation it also lists the
product source paths. One path per line inside the fence.

```files
tests/run.sh
docs/TEST_MATRIX.md
docs/stories/US-085-quick-gate-test-cuts.md
docs/stories/US-085-quick-gate-test-cuts.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a (test-suite change) |
| Integration | full suite green in WSL via `scripts/wsl-gate.sh`, message trace clean |
| E2E | n/a |
| Platform | Git Bash `TESTS_ONLY` runs of the touched Windows cases (junctions, scout merge); the orchestrator's one Git Bash `validate.sh quick` run is the 2m00s measurement |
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

- `tests/run.sh`: fixture templates built in the background; one Python for the
  merged settings files; the cheapest case for the untraced nested run; the
  `story_worktree_blocked_by_*` cases start first.
- The 2m00s target is still out of reach (see Evidence); the decision whether it
  changes stays with the human.

## Workpad

Execution state lives in `docs/stories/US-085-quick-gate-test-cuts.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- WSL (Debian, `scripts/wsl-gate.sh quick`, same command, alternated): before
  16.6 s, after 15.3 s and 15.6 s; both 164 passed / 12 n/a (no shellcheck or
  tree-sitter there), message trace clean.
- WSL `TESTS_TIMES` run, cases phase (8 jobs): 12.9 s before, 9.8 s after.
- WSL serial run (`TESTS_JOBS=1`), processes started per full suite (Linux
  PIDs, threads included): 23,049 before, 21,270 after (−7.7%).
- Git Bash `TESTS_ONLY` runs, all passed: `scout_install_merge
  scout_install_modes`; the junction cases with `story_worktree_blocked_by_format`
  and a throwaway probe that confirmed the copied started repo's worktree list,
  gitdir file and remote URL carry the new folder name.
- shellcheck 0.12.0 on `tests/run.sh`: clean.
- Git Bash `validate.sh quick` (2m00s measurement): run once by the
  orchestrator, not here (handle leak). Expected: green, about 8% fewer
  processes than the 450 s baseline, so still far over 2m00s. Gap and target
  decision: open, for the human.
- Final pass: orchestrator's Git Bash `validate.sh quick` on 1affe80 (2026-12-25): exit 0, 394 s wall (baseline 450 s, −12%), 172 passed / 4 n/a, System handles +35,499. The 2m00s target is still not met (gap about 274 s); the target decision stays open for the human (ROADMAP Open Decisions).
