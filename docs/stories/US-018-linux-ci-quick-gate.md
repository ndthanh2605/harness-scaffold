# US-018 Linux CI Quick Gate

## Status

done

<!-- State machine: see docs/HARNESS.md → ### State Machine (stories push to
     main directly; no PR gate). -->

## Lane

normal

Risk flags (2): cross-platform (the gates run on Linux, not only on Windows
Git Bash) and external systems (GitHub Actions). No hard gate: the workflow
only consumes a CI service; it changes no provider behavior. Human approved
the story on 2026-12-10.

## Product Contract

Every push to `main` of this repository runs `bash scripts/validate.sh quick`
on a Linux runner. The rung therefore runs `scripts/harness-check.sh`,
`shellcheck` over the quick scope (installed on the runner, so the check is
not skipped) and `tests/run.sh`. A failing gate turns the run red.

The workflow exists for this repository only. It is not in the install
manifest, so consumer repos never receive it.

Why: `docs/GARDEN_LEDGER.md` row `platform-masked-defect` records two defects
that MSYS hid on Git Bash (`8ea0076` CRLF in `harness-check.sh`; mutation
`AC9-crlf` in `commit-lint.sh`). A second platform is the cheapest place to
catch that class.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` — "No CI Runs the Harness Gates on a Second
  Platform".
- `docs/ROADMAP.md` — Phase 2b.
- `docs/GARDEN_LEDGER.md` — row `platform-masked-defect`.

## Acceptance Criteria

1. `.github/workflows/quick.yml` runs on `push` to `main` and on
   `workflow_dispatch`, on `ubuntu-latest`, with one job whose only gate
   step is `bash scripts/validate.sh quick`. No secrets, no write
   permissions (`permissions: contents: read`), no matrix, no cache.
2. The first run on `main` after the push is green, and its log shows
   `ok: shellcheck` (not `skip: shellcheck not installed`) and
   `tests/run.sh: all N case(s) passed.` with N equal to the local count.
3. The run fails on a real defect: on a throwaway branch with one injected
   defect, a `workflow_dispatch` run on that branch is red at the expected
   gate. The branch is deleted afterwards and nothing from it reaches `main`.
4. The workflow is not shipped: `scripts/install-harness.sh` does not
   reference `.github/`, and a fresh install into a temp dir creates no
   `.github/` directory.
5. `bash scripts/validate.sh quick` stays green locally; no test case is
   dropped or narrowed.

## Design Notes

- Steps: `actions/checkout@v4`, then `bash scripts/validate.sh quick`.
  `ubuntu-latest` ships `shellcheck`; if its version reports findings the
  local 0.12.0 does not, that is a finding for this story (see Stop
  Conditions), not something to suppress.
- `workflow_dispatch` exists for AC3: once the file is on `main`, a run can
  be started on any branch with `gh workflow run quick.yml --ref <branch>`.
- Checkout on Linux keeps LF endings, so CRLF fixtures in `tests/run.sh`
  stay as the test writes them.

## Invariants & Flex

- `[INVARIANT]` The workflow runs exactly `bash scripts/validate.sh quick`;
  CI does not get its own gate list. The rung stays the single source of
  what "quick" means.
- `[INVARIANT]` Repo-local only: nothing under `.github/` enters the install
  manifest.
- `[INVARIANT]` No gate is weakened to make Linux green: no skipped case, no
  shellcheck disable directive, no `continue-on-error`.
- `[FLEX]` Workflow and job names, the `concurrency` setting, and the
  throwaway branch's name and injected defect.

## Declared Files

```files
.github/workflows/quick.yml
docs/stories/US-018-linux-ci-quick-gate.md
docs/stories/US-018-linux-ci-quick-gate.workpad.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | — |
| Integration | `bash scripts/validate.sh quick` green locally (AC5) |
| E2E | — |
| Platform | GitHub Actions run on `main` green with `ok: shellcheck` and the full case count (AC2); dispatched run on a throwaway branch with an injected defect red (AC3) |
| Release | Fresh install into a temp dir has no `.github/` (AC4) |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- The Linux run fails on a gate that passes locally. That is a real
  platform-masked defect: record it, and get a human decision on fixing it
  in this story (adds files to Declared Files) or in a follow-up story.
- A planned interface, signature, dependency, or data model does not work as
  specified and must change.
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.
- The only way to make something pass is a workaround, `TODO`/`FIXME`/`HACK`,
  or a suppressed warning / type error.
- An architecture constraint must be bent.

## Harness Delta

- This repository now has CI: `.github/workflows/quick.yml`. A push to
  `main` that breaks `validate.sh quick` on Linux shows a red run.
- Ledger row `platform-masked-defect` moved from `proposed` to
  `promoted-L0`.
- Observed, not changed: `.harness/quick` skips shellcheck when the tool is
  missing, so a local green rung can lint nothing (this session had no
  shellcheck). CI is now the place the lint is guaranteed to run.

## Workpad

Execution state lives in `docs/stories/US-018-linux-ci-quick-gate.workpad.md`.

## Evidence

- Pushed: 7a30285..90e8614 to origin/main on 2026-12-10.
- AC2: run 48479569497 on `90e8614` (`ubuntu-latest`, bash 5.3.9,
  shellcheck 0.11.0) green: `ok: shellcheck: shell gates clean`,
  `tests/run.sh: all 25 case(s) passed.` (local count 25).
  https://github.com/ndthanh2605/harness-scaffold/actions/runs/48479569497
- AC3: throwaway branch `ci-probe/us-018` (commit `eb10c80`, one injected
  unquoted `ls $1` in `.harness/e2e.example`), `gh workflow run quick.yml
  --ref ci-probe/us-018` → run 48481669276 `failure`: shellcheck SC2086 at
  `.harness/e2e.example line 17`, then `quick: FAIL — shellcheck reported
  the issues above ...`, exit 1. Branch deleted on origin and locally;
  no ref contains `eb10c80`; `origin/main` stayed at `90e8614`.
  https://github.com/ndthanh2605/harness-scaffold/actions/runs/48481669276
- Pushed: `90e8614..da54490` to origin/main on 2026-12-10 (0a00ac2 docs,
  da54490 supervise evidence); CI run 48485245556 on `da54490` green. No
  other session's commits.
- Human approved in chat on 2026-12-10, including the four supervise
  items: CI (GitHub Actions) accepted as an architecture / external-system
  change; ledger `platform-masked-defect` stays `promoted-L0` at count 2;
  backlog `implemented` and ROADMAP tick kept; shellcheck absent locally
  accepted (option a): the lint runs in CI after the push.
