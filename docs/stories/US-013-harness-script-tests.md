# US-013 Harness Script Tests

## Status

todo

<!-- State machine: see docs/HARNESS.md → ### State Machine (stories push to
     main directly; no PR gate). -->

## Lane

normal

## Product Contract

The scripts that keep this harness's gates honest (`scripts/harness-check.sh`,
`scripts/validate.sh`, `scripts/install-harness.sh`) have no committed tests.
Each past defect was proven with a throwaway fixture in a scratchpad. Then it
was caught again only by `harness-supervise` (L2) or by a real consumer
install. The 2026-12-08 audit counted 6 of 13 `fix` commits as defects that L0
never saw.

This story adds a committed regression suite, `tests/run.sh`, with one case
per past defect plus a golden install test, and wires it into a repo-local
`.harness/quick`. `bash scripts/validate.sh quick` then fails on any of these
regressions before review. Closes backlog item "Harness Scripts Have No
Committed Tests (Including a Golden Install Test)" and unblocks "Shell Gates
Are Not Linted" and "No CI Runs the Harness Gates on a Second Platform".

## Relevant Product Docs

- `docs/HARNESS.md` — Validation Ladder, Growth Rule (rung 3: test or fixture).
- `docs/HARNESS_BACKLOG.md` — the item above, with commit evidence.
- `docs/ROADMAP.md` — Phase 2b.
- `.harness/README.md` — hook contract (a hook prints why before it exits).

## Acceptance Criteria

- AC1: `bash tests/run.sh` runs every case in its own `mktemp -d` copy and
  never writes to the repository tree. It prints one `ok:` or `FAIL:` line per
  case, and each `FAIL:` line names the case and the expected outcome. It
  exits 1 if any case fails and 0 otherwise.
- AC2: It covers one case per fixed defect:
  - `validate.sh`: a hook that prints `skip` and exits non-zero fails the rung
    (`d2f9157`). A hook that prints `skip` and exits 0 passes.
  - `harness-check.sh`: an epic packet under `docs/stories/epics/E01-*/`
    that is missing `## Status` fails (`d2f9157`).
  - `harness-check.sh`: a CRLF story packet with every section validates, and
    a CRLF packet missing `## Status` fails (`8ea0076`).
  - `harness-check.sh`: a non-numeric `HARNESS_BUDGET_*` prints one `warn:`
    line and no shell error (`452b78e`).
  - `harness-check.sh`: a shipped file citing `docs/decisions/0008-*.md` or
    `Decision 0009` fails (`f6a9d40`).
  - `harness-check.sh`: a local-only skill re-added to the manifest fails,
    and a new skill missing from the manifest fails (`26c95be`).
- AC3: Golden install. Run `install-harness.sh -y` into a fresh git repo, then
  run `harness-check.sh` inside it: it passes, and `harness-git-land` is not
  installed. Run it again into a repo that already has a `CLAUDE.md` with
  content outside the managed block and a non-harness `docs/own.md`: both
  survive unchanged (`1f76407`). A second install run is idempotent: no
  diff.
- AC4: A repo-local `.harness/quick` runs `tests/run.sh`.
  `bash scripts/validate.sh quick` runs it and fails when it fails. The
  install manifest is unchanged: neither `tests/` nor `.harness/quick` ships.
- AC5: Mutation proof. For each AC2 case, reverting its original fix in a
  temp copy of the script makes that case print `FAIL:`. Recorded in the
  workpad, one line per case.
- AC6: The 10-line CRLF justification comment in `scripts/harness-check.sh`
  shrinks to one line that points at the AC2 CRLF case. Ledger row
  `crlf-justification-comment` moves to `promoted-test`.
- AC7: Wall time of `bash scripts/validate.sh quick` is measured on Git
  Bash/Windows and recorded in the workpad. If it exceeds 60 s, record that as
  a Note with the slowest case. Do not drop cases to meet it.

## Design Notes

- Plain bash under `set -euo pipefail` with a `trap ... ERR` that prints the
  failing line (ledger `silent-exit-under-pipefail`). Dependencies are bash,
  git, and coreutils only, the same as the scripts under test.
- Each case is a function `case_<name>` that builds its fixture in a temp dir
  (a copy of the scripts and docs, not a clone, so uncommitted changes are
  tested), runs the script, and asserts on exit code and output.
- Run cases sequentially. Parallel runs are an optimisation for AC7, only if
  it needs one.
- `git config core.autocrlf false` in every temp repo (ROADMAP Working Notes).

## Invariants & Flex

- `[INVARIANT]` Stricter only: no existing `harness-check.sh` or
  `validate.sh` rule is removed or weakened. The only change to
  `harness-check.sh` is the comment in AC6.
- `[INVARIANT]` No new dependency (no bats, no shellcheck in this story).
- `[INVARIANT]` The install manifest does not change. `tests/` and
  `.harness/quick` are repo-local.
- `[INVARIANT]` AC proof method: `tests/run.sh` output plus the AC5 mutation
  log in the workpad.
- `[FLEX]` Case names, helper layout inside `tests/run.sh`, and message
  wording, provided AC1 holds.

## Declared Files

```files
tests/run.sh
.harness/quick
scripts/harness-check.sh
scripts/README.md
docs/stories/US-013-harness-script-tests.md
docs/stories/US-013-harness-script-tests.workpad.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/GARDEN_LEDGER.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | — |
| Integration | `bash tests/run.sh`: every AC2 and AC3 case prints `ok:`, rc 0 |
| E2E | — |
| Platform | `bash scripts/validate.sh quick` green on Git Bash/Windows with the timing recorded (AC7); AC5 mutation log in the workpad |
| Release | — |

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
- A case cannot be made to fail by reverting its fix (AC5). The case is then
  not proving anything. Record it instead of keeping it.

## Harness Delta

- This repo's `validate.sh quick` gains a regression suite for its own gates.
- Growth Rule rung 3 (test or fixture) gets its first promotion
  (`crlf-justification-comment`).

## Evidence

Pending.

## Workpad

Execution state lives in `docs/stories/US-013-harness-script-tests.workpad.md`.
