# US-054 Quick Gate Speed Again

## Status

in_progress

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Product Contract

`bash scripts/validate.sh quick` is the push gate (step 2 of
`harness-git-push`). US-027 brought it to 1m25s against a 2m00s target on the
Windows Git Bash dev machine; since then US-028..US-047 took the suite from
42 to 133 cases, and on 2026-12-24 the rung took 9m27s (user 3m58s, sys
15m07s) at `c2eaded`. System time dominates: the cost is process creation.
After this story the same rung, with the same cases, the same assertions and
the same message trace, costs less: the suite's own helpers and runner create
fewer processes, the slowest cases start first, and shellcheck runs while the
suite runs. `tests/run.sh` can also print where the time went
(`TESTS_TIMES=<n>`), so the next speed story starts from a measurement. No
shipped script changes.

Source: the human's 2026-12-24 request ("gate push dang run kha cham").

## Relevant Product Docs

- `docs/HARNESS.md` → `## Validation Ladder`
- `docs/stories/US-027-quick-gate-speed.md` (2m00s target, technique)
- `docs/stories/US-030-quick-gate-speed-after-update-mode.md` (shipped-script
  process cuts, differential proof)
- `docs/stories/US-013-*` AC7 (no case may be dropped), US-043 (message trace)

## Acceptance Criteria

- AC1: Before optimizing, the workpad records a profile: per-case wall time of
  a full run, the time of `harness-check.sh` and of shellcheck on their own,
  and process counts of a full traced run by source file and line. The cuts
  in AC3 cite it.
- AC2: `TESTS_TIMES=<n> bash tests/run.sh` prints the wall time of setup, of
  the cases, and of the message trace, then the `<n>` slowest cases. Without
  it the output is unchanged.
- AC3: The suite and the hook cost less at the profiled hot spots: fixture
  repos copied from templates built once, expectation matching without a
  process, the message trace looked up in a table, the slowest cases started
  first, shellcheck run alongside the suite.
- AC4: Proof is unchanged: every case of `ALL_CASES` is still registered and
  passes; no assertion is removed; the full run still checks the message
  trace; `.harness/quick` still fails the rung on a shellcheck finding and
  says `skip:` when shellcheck is missing; nothing Windows-only is added.
- AC5: Before/after is measured A/B under the same load (base `0c86ca3` and
  this branch run at the same time, twice, order swapped), reporting `real`,
  `user` and `sys`. The packet states the speed-up reached and whether the
  standing 2m00s target (US-027) is reachable on this machine.

## Design Notes

- Commands: `bash scripts/validate.sh quick`, `bash tests/run.sh`,
  `TESTS_ONLY=<cases> bash tests/run.sh`, `TESTS_TIMES=<n> bash tests/run.sh`,
  `bash .harness/quick`.
- Domain rules: on MSYS each process (fork, exec) costs about 80 ms of CPU on
  this machine, and under load its wall latency is several times that. The
  suite is bound by process count, not by any one slow case.
- Shipped scripts (`install-harness.sh`, `harness-check.sh`,
  `story-worktree.sh`) create most of the processes; cutting them needs the
  differential proof of US-030 and collides with US-049/US-052/US-053, so it
  is proposed, not done here (see `## Harness Delta`).
- Linux CI (`quick.yml`) runs the same hook and suite: bash and coreutils
  only, no Windows-only path.

## Invariants & Flex

- `[INVARIANT]` Every case name in `ALL_CASES` stays registered and runs in
  the full suite; no case is dropped, merged or skipped; no assertion is
  removed or weakened (US-013 AC7).
- `[INVARIANT]` The message trace of a full run (US-043) checks the same
  messages with the same result.
- `[INVARIANT]` `.harness/quick` fails the rung on a shellcheck finding or a
  failing case, and prints a `skip:` line when shellcheck is missing.
- `[INVARIANT]` No shipped file changes (`scripts/`, `.harness/*.example`,
  skills, templates).
- `[INVARIANT]` AC5 proof method: A/B under the same load, `real`/`user`/`sys`.
- `[FLEX]` Helper internals, the slow-first pattern, the `TESTS_TIMES` output
  format, the order of the hook's lines.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

```files
tests/run.sh
.harness/quick
docs/stories/US-054-quick-gate-speed-again.md
docs/stories/US-054-quick-gate-speed-again.workpad.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | `has_out` equals `grep -qF` on a table of patterns (glob characters, empty, multi-line); a seeded failing expectation still fails |
| Integration | `bash scripts/validate.sh quick` with shellcheck on `PATH` ends `=== validate:quick passed ===`, every case passed, message trace clean; `.harness/quick` fails on a seeded shellcheck finding |
| E2E | |
| Platform | Linux CI `quick.yml` green after landing (orchestrator) |
| Release | |
| Model/Property | |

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

- Made: `TESTS_TIMES=<n>` in `tests/run.sh` (phase times and slowest
  cases), so the next speed story starts from a measurement.
- Proposed (follow-up story, not done here): the shipped scripts create
  about 55% of the suite's processes (profile in the workpad):
  `install-harness.sh` per-file `cp -p` and `cmp -s` (about 1.3k per run of
  the suite) and its fixed path plumbing (`dirname`, `basename`, `cd`/`pwd`
  subshells, about 4 per install, 130 installs); `harness-check.sh` fixed
  per-run cost (`dirname`, three `find | sort`, three
  `$(budget_or_default …)`, about 15 of 35 processes per run, 86 runs);
  `story-worktree.sh` (1.9k external commands, mostly `git`). Each needs the
  US-030 differential proof, and the last two collide with US-049, US-052
  and US-053. Test side: a pre-installed template for `mk_update_repos` and
  the scout install cases.
- Machine note for the human: the dev machine's per-process cost (about
  80 ms of CPU under load) sets the floor; a Defender exclusion for the temp
  folder the suite writes to is a machine setting only the human can make.

## Workpad

Execution state lives in `docs/stories/US-054-quick-gate-speed-again.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Commits: `ea1207a` (packet, profile), `847c474` (suite and hook cuts,
  `TESTS_TIMES`).
- AC1: profile in the workpad `## Profile (AC1)`: per-case and per-group
  wall times of a full run, `harness-check.sh` 3.4 s and shellcheck 9.7 s
  alone, about 18k processes per full run by source and line.
- AC2: `TESTS_TIMES=3 TESTS_ONLY="…9 cases…" bash tests/run.sh` printed
  `wall ms: setup 8401, cases 101500 (8 in parallel), message trace 39` and
  the 3 slowest cases; `TESTS_TIMES=x` exits 2 with
  `Error: TESTS_TIMES must be a positive whole number`; without it the
  output has no `time:` line.
- AC3/AC4: A/B round 1, `bash scripts/validate.sh quick` with shellcheck on
  `PATH`, base `0c86ca3` and branch `847c474` started 2 s apart in two
  clones: both `all 133 case(s) passed.`, `=== validate:quick passed ===`,
  branch `ok: shellcheck: shell gates clean`. Mutations: `expect_out "hook
  exit 4"` and `expect_no_out "opted out"` in `validate_skip_nonzero` each
  fail the case with the expected message; `has_out` equals `grep -qF` on 13
  patterns (glob characters, `\n` text, empty, multi-line). `.harness/quick`
  with a stub suite: clean lint + passing suite exits 0; clean lint +
  failing suite exits 1; a seeded SC2086 in `scripts/new-story.sh` prints
  the finding and `quick: FAIL — shellcheck reported …`, exits 1; no
  shellcheck on `PATH` prints `skip: shellcheck not installed …`, exits the
  suite's code. One output change: a failing suite no longer adds the
  hook's own `quick: FAIL — line N exited 1 with no message` line (the
  suite's `FAIL:` lines and validate.sh's `hook exit 1` remain).
- AC5: before/after under the same load (12 CPUs at about 94% from other
  agents' suites):

  | Run (same time) | real | user | sys | user+sys |
  | --- | --- | --- | --- | --- |
  | base `0c86ca3`, round 1 | 15m44.3s | 4m15.6s | 17m40.9s | 21m56.5s |
  | branch `847c474`, round 1 | 15m10.6s | 3m59.8s | 16m32.6s | 20m32.4s |

  CPU −6.4%, wall −3.6%. Round 2 (order swapped) is void: the machine ran
  out of kernel resources (non-paged pool 4.8 GB, `git.exe` failing with
  0xC000009A), both runs failed 7 cases with exit 127 and download errors,
  and later every `git` call failed. The profile predicted about 1.6k fewer
  processes of 18k (−9%), which matches the CPU drop.
- Target: the 2m00s target of US-027 is not reachable by the suite-side
  cuts alone. At about 18k processes per run and about 80 ms of CPU each
  under load, a run needs about 20 CPU-minutes; it is reachable only if the
  shipped scripts lose about half their processes (Harness Delta) and the
  machine is not shared. An unloaded measurement was not possible today.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-054-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
