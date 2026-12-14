# US-030 Quick Gate Speed After Update Mode

## Status

done

<!-- State machine — transition only when the gate is fully met:
  todo         → in_progress  : agent fills in US-030-quick-gate-speed-after-update-mode.workpad.md (new-story.sh created it), runs pull skill, begins implementation
  in_progress  → human_review : workpad checked, validation green, deviations recorded + ratified, no uncommitted changes
  human_review → merging      : human approves in chat, recorded in workpad Notes
  human_review → rework       : human posts actionable feedback
  rework       → in_progress  : agent resets workpad, re-implements
  merging      → done         : pushed to origin/main, test matrix updated, Evidence complete
  any          → blocked      : external blocker documented, human action needed
-->

## Lane

normal

Risk flags: Existing behavior (`.harness/deviation-scan.example` and
`scripts/install-harness.sh` are shipped to consumers, their output must stay
byte-identical, and `tests/run.sh` holds 45 cases whose verdicts must not
change), Cross-platform (the cost is specific to Windows Git Bash, CI runs on
Linux, and the ledger records `platform-masked-defect`). No hard gate. Scope
chosen by the human at intake on 2026-12-14: the two shipped scripts only,
not the test fixtures.

## Product Contract

`bash scripts/validate.sh quick` runs at every commit and every push. US-027
brought it to 1m25s against a 2m00s target; US-028 added the update-mode
install cases and it now takes 1m46s to 1m58s on the Windows Git Bash dev
machine (2026-12-14), close enough to the target that ordinary variance
(about 6 s) can cross it. System time dominates (sys about 3m50s), so the
cost is process creation across the 8 parallel jobs, not one slow tail.

After this story the same rung, with the same cases and the same checks,
runs well under 2m00s because the two shipped scripts the slow cases drive,
`.harness/deviation-scan.example` and `scripts/install-harness.sh`, create
fewer processes. Consumers running those scripts get the same speed-up and
exactly the same output.

Backlog: "Quick Gate Is Back Near 2m00s After the Update-Mode Cases".

## Relevant Product Docs

- `docs/HARNESS.md` → `## Validation Ladder`
- `docs/HARNESS_BACKLOG.md` item "Quick Gate Is Back Near 2m00s After the
  Update-Mode Cases"
- `docs/ADOPTION.md` (installer behavior, `--update`, `--override`,
  `--dry-run`)
- `docs/stories/US-027-quick-gate-speed.md` (technique and proof method)
- `docs/stories/US-013-*` AC7 (no case may be dropped)

## Acceptance Criteria

- AC1: Before any optimization, the workpad records a baseline of at least
  two `time bash scripts/validate.sh quick` runs (real, user, sys, case
  count) and a profile of the two scripts: how many subprocesses one
  `deviation-scan.example` run and one `install-harness.sh` fresh/update run
  create, and where (per file, per manifest entry, fixed). The cuts chosen
  in AC2 cite this profile.
- AC2: The hot spots named in AC1 create fewer processes: per-file or
  per-line `grep`/`sed`/`awk`/`cmp`/`$(...)` calls are folded into single
  passes or bash builtins where the profile shows they matter.
- AC3: Behavior is unchanged. A differential run of each rewritten script,
  old against new, on the same inputs gives byte-identical stdout, stderr,
  exit code and resulting file tree (installer: fresh, re-run, `--update`,
  `--dry-run`, `--override`; deviation-scan: the scenarios of the
  `deviation_scan_*` cases). Every rewritten rule is killed by a mutation
  that really changes its behavior (the mutated file is reread to confirm it
  differs, ledger row `mutation-not-applied`).
- AC4: Proof is unchanged. Every case in `ALL_CASES` before the story is
  still registered and passes (45 or more), and Linux CI `quick.yml` is
  green on the pushed range.
- AC5: `time bash scripts/validate.sh quick` on the Windows Git Bash dev
  machine, shellcheck on `PATH`, reports `real` of 1m40s or less in two
  consecutive runs. The workpad records a before/after table.

## Design Notes

- Commands: `bash scripts/validate.sh quick`, `bash tests/run.sh`,
  `TESTS_ONLY=<case> bash tests/run.sh`, `bash .harness/deviation-scan.example`,
  `bash scripts/install-harness.sh [--update|--override|--dry-run] <target>`.
- Domain rules: on MSYS each `fork`/`exec` is expensive; a `$(...)` or a
  pipeline stage inside a loop over manifest lines or files multiplies it.
  Bash builtins (`[[ =~ ]]`, parameter expansion, `read`, `mapfile`) and one
  `awk` pass over many files cost one process or none.
- The `file://` installer run in `install_update_keeps_seeds` stays: it is
  the only proof of the remote (`curl | bash`) path. Its ~49 `curl` calls
  are fixed by the remote protocol (one fetch per file) and are not a target.
- Both scripts run in consumer repos on Linux, macOS and Git Bash: only
  bash, POSIX tools and the gawk/mawk/BSD awk common subset.

## Invariants & Flex

- `[INVARIANT]` Every case name in `tests/run.sh` `ALL_CASES` stays
  registered and runs in the full suite; no case is dropped, merged away, or
  skipped (US-013 AC7). `tests/run.sh` itself is not edited.
- `[INVARIANT]` `scripts/install-harness.sh` interface: arguments, options,
  every message line, exit codes, the files it creates/updates/skips, and
  the remote `curl | bash` path. No new state file in consumer repos
  (US-028 decision).
- `[INVARIANT]` `.harness/deviation-scan.example` interface: arguments,
  environment variables, output text and exit codes.
- `[INVARIANT]` AC3/AC4 proof method: differential run, a mutation per
  rewritten rule, the full suite, and Linux CI.
- `[FLEX]` How processes are cut: which loops are folded, helper functions,
  and the profiling method.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

```files
.harness/deviation-scan.example
scripts/install-harness.sh
docs/stories/US-030-quick-gate-speed-after-update-mode.md
docs/stories/US-030-quick-gate-speed-after-update-mode.workpad.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | Per rewritten rule: the covering `TESTS_ONLY=<case> bash tests/run.sh` green, then red under a mutation of that rule |
| Integration | Differential run old vs new script, byte-identical; `time bash scripts/validate.sh quick` with shellcheck on `PATH` ends `=== validate:quick passed ===`, `all 45 case(s) passed` (or more), `real` ≤ 1m40s twice |
| E2E | |
| Platform | Linux CI `quick.yml` green on the pushed range |
| Release | |
| Model/Property | Not needed: no state machine or protocol is owned by this story |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- A planned interface, signature, dependency, or data model does not work as
  specified and must change.
- The implementation needs a file not in `## Declared Files` (including
  `tests/run.sh`).
- An acceptance criterion's proof method has to change.
- The only way to make something pass is a workaround, `TODO`/`FIXME`/`HACK`,
  or a suppressed warning / type error.
- An architecture constraint must be bent.
- The profile shows the two scripts cannot carry the 1m40s target, or it
  cannot be met without dropping or loosening a case or a check (hard gate:
  ask the human).

## Harness Delta

- Faster `deviation-scan.example` and `install-harness.sh` for consumers and
  a faster quick rung; no change to what either proves.

## Workpad

Execution state lives in `docs/stories/US-030-quick-gate-speed-after-update-mode.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Commits `9bade9d` (packet, backlog accepted), `6d3390f` (fork cuts in
  `.harness/deviation-scan.example` and `scripts/install-harness.sh`),
  `a2d00f8` (supervise result), `d678ec0` (approval).
- Pushed: c0daff7..d678ec0 to origin/main on 2026-12-14. Linux CI `quick`
  run 49321085788 green on `d678ec0`.
- AC1: baseline, per-case times and the `bash -x` process profile of both
  scripts are in the workpad Notes.
- AC2/AC3: differential runs byte-identical, 41 deviation-scan scenarios and
  17 installer scenarios (output, rc, target tree, temp files left);
  mutations 18/18 (scan) and 8/8 (installer) killed, each confirmed applied.
  `harness-supervise` reran both differentials (41/41, 17/17) and the gate;
  no defect.
- AC4: 45 cases registered and green; Linux CI green (above).
- AC5: `validate.sh quick` real 1m23.5s and 1m24.1s (control with the old
  scripts under the same load: 1m35.0s); supervise rerun 1m31.8s.
