# US-106 Pin Install Source

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

tiny

## Blocked By

None

## Product Contract

A team installing the harness into a private repository (Linux, over SSH) is
shown a pinned install first: from a checkout of a chosen commit (vendored or an
internal mirror), or by `curl` with the same commit SHA or tag in the fetched
script's URL and in `HARNESS_SOURCE_BASE_URL`. The `main` form follows as the
moving option. Upgrades with `--update` stay on the chosen ref. Docs and help
text only: the installer's behaviour does not change.

Source: `docs/HARNESS_BACKLOG.md` → "Pin the Install Source" (human-approved).

## Relevant Product Docs

- `docs/ADOPTION.md` → "Step 1: Install the harness", "Upgrading an Existing Install"
- `README.md` → "Install Harness Into A Project"
- `scripts/README.md` (shipped)

## Acceptance Criteria

- AC1: `docs/ADOPTION.md` Step 1 shows the pinned forms first (checkout of a
  commit; `curl` with one `base` ref used for both the script URL and
  `HARNESS_SOURCE_BASE_URL`, the variable set on `bash`, not `curl`), then the
  `main` form as the moving option; it says an internal mirror is a `base` that
  serves raw files of that ref and that a mirror needing a login takes the
  checkout form.
- AC2: "Upgrading an Existing Install" shows how `--update` stays pinned (move
  the checkout; or set the new ref in both places for `curl`).
- AC3: `install-harness.sh --help` explains the source (checkout vs
  `HARNESS_SOURCE_BASE_URL`, default `main`) and lists a pinned `curl` example
  before the `main` ones; no code outside the `usage` heredoc changes.
- AC4: `README.md` and `scripts/README.md` say their `curl` lines install the
  moving `main` and point to the pinned forms; shipped text cites no story ID.

## Design Notes

- Commands: `install-harness.sh --help` (text only).
- Domain rules: piped through `bash -s`, the installer has no checkout beside
  it, so it downloads each file from `$HARNESS_SOURCE_BASE_URL/<path>`
  (default `.../harness-scaffold/main`); a pinned script URL alone still installs
  `main`'s files.

## Invariants & Flex

- `[INVARIANT]` No behaviour change in `scripts/install-harness.sh`: only the
  `usage` heredoc text.
- `[INVARIANT]` No tags or releases are added to the repository.
- `[INVARIANT]` `docs/TEST_MATRIX.md` is append-only.
- `[FLEX]` Wording, section headings, placeholder names.

## Declared Files

```files
docs/stories/US-106-pin-install-source.md
docs/stories/US-106-pin-install-source.workpad.md
docs/ADOPTION.md
docs/TEST_MATRIX.md
README.md
scripts/README.md
scripts/install-harness.sh
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a (docs and help text) |
| Integration | `bash tests/run.sh` (no case pins the help text; install cases unchanged); `bash scripts/install-harness.sh --help` prints the new text |
| E2E | n/a |
| Platform | `bash scripts/validate.sh quick` |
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

None beyond the docs and help text above.

## Workpad

Execution state lives in `docs/stories/US-106-pin-install-source.workpad.md`.

## Evidence

- Approved by the human (2026-12-26). `bash scripts/install-harness.sh --help` read by the orchestrator: the Source paragraph and the pinned examples come first.
- Orchestrator final pass (speed mode): Git Bash `validate.sh quick` on fb3b725: 200 passed, 5 n/a, shellcheck SC2016 in the new case fixed in c346039 (shellcheck clean, case rerun green); `bash scripts/wsl-gate.sh quick` on c346039: 193 passed, 12 n/a; harness-check 106 packets clean. Pushed: 2a1e8b5..c346039 to origin/main on 2026-12-26 (7d8cb49 is the gardener sweep's ledger commit). Linux CI run 51933319806: 203 passed, 2 n/a, shellcheck clean.
- Skipped by speed mode: red-before proof and an independent `harness-supervise` pass; `human_review → merging` approved by the orchestrator under the user's go-ahead.
- Backfill (2026-12-26): independent supervise ran the documented checkout and curl forms offline (they work); fixed the contradicting commit message and the matrix row in 121e1c3; the pre-existing wrong-source bug it found became US-107. Pushed: c82d664..b4ac82b to origin/main on 2026-12-26. Final pass on b4ac82b: Git Bash `validate.sh quick` 201 passed, 5 n/a, shellcheck clean; `wsl-gate.sh quick` 194 passed, 12 n/a; Linux CI run 51950523058: 204 passed, 2 n/a.
