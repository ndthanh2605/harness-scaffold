# US-027 Quick Gate Speed

## Status

done

<!-- State machine — transition only when the gate is fully met:
  todo         → in_progress  : agent fills in US-027-quick-gate-speed.workpad.md (new-story.sh created it), runs pull skill, begins implementation
  in_progress  → human_review : workpad checked, validation green, deviations recorded + ratified, no uncommitted changes
  human_review → merging      : human approves in chat, recorded in workpad Notes
  human_review → rework       : human posts actionable feedback
  rework       → in_progress  : agent resets workpad, re-implements
  merging      → done         : pushed to origin/main, test matrix updated, Evidence complete
  any          → blocked      : external blocker documented, human action needed
-->

## Lane

normal

Risk flags: Existing behavior (`scripts/harness-check.sh` is shipped to
consumers and `tests/run.sh` holds 41 cases whose verdicts must not change),
Cross-platform (the cost is specific to Windows Git Bash, CI runs on Linux,
and the ledger already records `platform-masked-defect` at count 2). No hard
gate applies: no case and no check is removed or loosened. If one has to be,
that is the "weakening validation" hard gate: stop and ask.

## Product Contract

`bash scripts/validate.sh quick` runs at every commit and every push. On
Windows Git Bash it took about 1m40s for 22 cases on 2026-12-09 and 4m26s
for 41 cases on 2026-12-14 (real 4m25.8s, user 2m06s, sys 6m44s). System
time dominates, so the cost is process creation, not the checks themselves.
A gate that slow invites skipping it or narrowing it with `TESTS_ONLY`
(ledger row `skipped-gate-reads-green`).

After this story, the same rung, with the same cases and the same checks,
runs in 2 minutes or less on the Windows Git Bash dev machine. The speed-up
comes from fewer process creations, chosen from a profile, not from less
proof.

Backlog: "Quick Gate Takes Over 90 Seconds on Git Bash".

## Relevant Product Docs

- `docs/HARNESS.md` → `## Validation Ladder`
- `docs/HARNESS_BACKLOG.md` item "Quick Gate Takes Over 90 Seconds on Git
  Bash"
- `docs/stories/US-013-*` AC7 (no case may be dropped)

## Acceptance Criteria

- AC1: Before any optimization, the workpad records a profile: the number of
  subprocesses one `harness-check.sh` run creates on this repo (and where:
  per packet, per manifest entry, fixed), and, for the slowest `tests/run.sh`
  cases, how their time splits between fixture setup and the checks they
  run. The optimizations chosen in AC2 cite this profile.
- AC2: The hot spots named in AC1 create fewer processes: per-line or
  per-packet `grep`/`sed`/`awk` calls are folded into single passes where the
  profile shows they matter, and cases that only read a fixture may share one
  copy of it.
- AC3: Proof is unchanged. Every case in `ALL_CASES` before the story is
  still registered and passes (41 or more). Every check whose code changed is
  shown killed by a mutation that really changes its behavior (the mutated
  file is reread to confirm it differs in effect, see ledger row
  `mutation-not-applied`). `harness-check.sh` keeps its messages and exit
  codes. Linux CI `quick.yml` is green on the pushed range.
- AC4: `time bash scripts/validate.sh quick` on the Windows Git Bash dev
  machine reports `real` of 2m00s or less, with shellcheck on `PATH`. The
  workpad records a before/after table (real, user, sys, case count).
- AC5: The `docs/ROADMAP.md` Working Notes entry on putting shellcheck on
  `PATH` names a command that works: on 2026-12-14 prepending the WinGet
  package folder it names still printed `skip: shellcheck not installed`.

## Design Notes

- Commands: `bash scripts/validate.sh quick`, `bash tests/run.sh`,
  `TESTS_ONLY=<case> bash tests/run.sh`, `bash scripts/harness-check.sh`.
- Domain rules: on MSYS each `fork`/`exec` is expensive; a `$(...)` or a
  pipeline stage inside a loop over packets or manifest lines multiplies it.
  Bash builtins (`[[ =~ ]]`, parameter expansion, `read`) and one `awk` pass
  over many files cost one process or none.
- Counting processes: no extra tooling. Candidates: `bash -x` trace line
  counts per command, or timing sections with `$SECONDS`/`date +%s%N`. The
  method is recorded in the workpad.

## Invariants & Flex

- `[INVARIANT]` Every case name in `tests/run.sh` `ALL_CASES` stays
  registered and runs in the full suite; no case is dropped, merged away, or
  skipped (US-013 AC7).
- `[INVARIANT]` `scripts/harness-check.sh` keeps its interface: arguments,
  every `ok:`/`warn:`/violation message text, and exit codes.
- `[INVARIANT]` `scripts/validate.sh` and `.harness/quick` behavior: the rung
  runs shellcheck when present, always runs every case, and reports a skip
  as a skip.
- `[INVARIANT]` AC3's proof method: the full suite plus a mutation per
  changed check, and Linux CI.
- `[FLEX]` How processes are cut: which loops are folded, helper functions,
  how a read-only fixture is shared, and the profiling method.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

```files
scripts/harness-check.sh
tests/run.sh
docs/stories/US-027-quick-gate-speed.md
docs/stories/US-027-quick-gate-speed.workpad.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | Per changed check: `TESTS_ONLY=<case> bash tests/run.sh` green, then red under a mutation of that check |
| Integration | `time bash scripts/validate.sh quick` with shellcheck on `PATH` ends `=== validate:quick passed ===`, `all 41 case(s) passed` (or more), `real` ≤ 2m00s |
| E2E | |
| Platform | Linux CI `quick.yml` green on the pushed range |
| Release | |
| Model/Property | Not needed: no state machine or protocol is owned by this story |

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
- The 2m00s target cannot be met without dropping or loosening a case or a
  check (hard gate: ask the human).

## Harness Delta

- Faster quick rung on Windows Git Bash; no change to what it proves.
- `docs/ROADMAP.md` Working Notes: a shellcheck `PATH` command that works.

## Workpad

Execution state lives in `docs/stories/US-027-quick-gate-speed.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Commits `50b45c5` (packet, ROADMAP Phase 4b, backlog accepted),
  `2d47f30` (one-pass `harness-check.sh`, case `harness_check_packet_rules`,
  ROADMAP shellcheck note), `51e5361` (D1: default `TESTS_JOBS` 8),
  `3dd0fe9` (supervise result), `b527281` (approval).
- Pushed: dd9b4fd..b527281 to origin/main on 2026-12-14.
- AC1: profile in the workpad `## Profile (AC1)`: harness-check 22.4 s, of
  which per-packet checks 12.35 s at ~45 ms per process.
- AC2/AC3: old vs new `harness-check.sh` output byte-identical on 18 seeded
  violations under 3 budget settings (and on harness-supervise's own 11);
  on this repo 22.4 s → 1.9 s. Mutations M1–M15 of the rewritten checks all
  killed (2 rerun by harness-supervise). 42 cases registered and green.
- AC4: `time bash scripts/validate.sh quick` with shellcheck on `PATH`:
  real 1m24.6s and 1m25.7s (harness-supervise: 1m25.8s), was 4m25.8s;
  `ok: shellcheck: shell gates clean`, `all 42 case(s) passed.`,
  `=== validate:quick passed ===`.
- AC5: ROADMAP note uses `cygpath -u`; the rung ran shellcheck.
- Platform: Linux CI run 49237012129 on `b527281` green:
  `ok: shellcheck: shell gates clean`, `ok: harness_check_packet_rules`,
  `all 42 case(s) passed.`, `=== validate:quick passed ===`.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-027-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
