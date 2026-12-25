# US-090 Suite Driver Fewer Processes

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (test suite only; no shipped script changes)

## Blocked By

None.

## Product Contract

`tests/run.sh` makes the same assertions with fewer process creations (each
fork and each exec is a new Windows process on Git Bash, tens of ms), toward the
2m00s target for `scripts/validate.sh quick` (docs/ROADMAP.md, Phase 19). No
assertion is dropped or weakened; no shipped script changes.

## Relevant Product Docs

- `docs/ROADMAP.md` → Phase 19
- `docs/HARNESS.md` → `## Validation Ladder`
- `docs/stories/US-085-quick-gate-test-cuts.md` (the previous suite cuts)

## Acceptance Criteria

- AC1: `run` and `run_stdin` exec a program (not a function or builtin) inside
  their `$( )`, so bash keeps no extra fork for it.
- AC2: git auto maintenance and auto gc are off for the whole run through
  exported `GIT_CONFIG_COUNT`/`GIT_CONFIG_KEY_n`/`GIT_CONFIG_VALUE_n`, appended
  to any the caller set; no case tests maintenance or gc.
- AC3: Driver bookkeeping without forks: one background subshell per case,
  reaped with `wait -n -p`, exit code and wall time kept in memory
  (`elapsed_ms` sets `REPLY`), summary reads files with builtins.
- AC4: Fixture helpers cost fewer processes: `new_fixture`/`new_repo` set a
  variable instead of being called in `$( )`; `mk_wp`, `dev_story`,
  `mk_packet`, `expect_file`, `expect_lf_block`, `expect_open_devs`, `lint`,
  `scout_py` lose their extra processes.
- AC5: The slowest cases start first, from a static list (`SLOW_FIRST`) taken
  from a Git Bash run; a stale entry stops the run with exit 2. The jobs
  default stays 8 (`TESTS_JOBS` overrides).
- AC6: Process creations of a full `bash tests/run.sh` drop, measured with
  strace in WSL (before/after in the workpad); no proof dropped: every
  assertion is kept, and rewritten helpers are shown to still fail on a
  mutated expectation.
- AC7: The full suite is green in WSL; shellcheck, `tests/script-conventions.sh`
  and `scripts/harness-check.sh` pass.

## Design Notes

- `$(exec cmd 2>&1)`: bash 5.2 keeps a fork in `$( )` when the command has a
  redirect; `exec` removes it. `is_program` checks `declare -F` and a table of
  builtins built once from `compgen -b`.
- The driver needs bash 5.1 (`wait -n -p`); the suite now says so and exits 2
  on an older bash. An EXIT trap per case was rejected: four cases set their
  own EXIT trap (`trap unlink_all EXIT`).
- `scout_py` keeps the resolved interpreter in `$WORK/scout-py` for the other
  cases: each Python launch is slow on Windows.

## Invariants & Flex

Mark load-bearing decisions so an implementer — especially a fast/weak model in
auto-accept — knows what must not change. See `docs/HARNESS.md` →
`### Plan Deviation Protocol`.

- `[INVARIANT]` Every assertion of every case stays; no shipped script changes.
- `[INVARIANT]` Output of the suite (ok/FAIL/n/a lines, summary, exit codes).
- `[FLEX]` Helper internals, the order cases start in.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

The complete list of files this story may create or modify. Adding a file not
listed here is a deviation when it crosses an `[INVARIANT]` — log it in the
workpad `## Deviations`. In a harness-only repo this lists the docs, skills, and
templates the story touches; once a project adds implementation it also lists the
product source paths. One path per line inside the fence.

```files
tests/run.sh
docs/stories/US-090-suite-driver-fewer-processes.md
docs/stories/US-090-suite-driver-fewer-processes.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | full `bash tests/run.sh` in WSL green; mutated expectations still fail; strace count before/after |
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

Document any harness updates made or proposed because of this story.

## Workpad

Execution state lives in `docs/stories/US-090-suite-driver-fewer-processes.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- WSL strace, full suite: 21,472 → 18,937 process creations; cases phase 21.0 s → 12.0 s (workpad).
- Git Bash `validate.sh quick` on eb0bd18 (orchestrator, 2026-12-26, all four Phase 19 stories landed): exit 0, 269 s wall (394 s before), 175 passed / 4 n/a.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-090-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
