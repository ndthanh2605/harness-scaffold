# US-020 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-020.md. -->

**Environment:** `win32:F:\Projects\harness-scaffold@2a9c0e6`

## Plan

- [x] 1. Red: add `tests/run.sh` case `deviation_scan_epic_branch` (AC1–AC4); run it on the current hook and see it fail.
- [x] 2. Green: epic-qualified branch parse and epic-scoped packet match in `.harness/deviation-scan.example`; several-packets message names the qualified form.
- [x] 3. Docs: `.harness/README.md` active-story line; hook header.
- [x] 4. Close-out: TEST_MATRIX row, backlog item archived, ROADMAP ticked, Evidence.

## Acceptance Criteria

- [x] AC1 qualified branch resolves the epic's packet (normal and bundle)
- [x] AC2 qualified branch, no packet in that epic → rc 1 with message
- [x] AC3 unqualified ambiguous → rc 1, message names the qualified form; unqualified unique unchanged
- [x] AC4 exact epic prefix match

## Validation

- [x] `TESTS_ONLY=deviation_scan_epic_branch bash tests/run.sh` — red on hook at `2a9c0e6`, green after
- [x] `bash scripts/validate.sh quick` — green with `ok: shellcheck`
- [x] CI `quick.yml` green on the pushed commit (run 48966787635 on 632a22d)

## Deviations

None.

## Notes

2026-12-12: Synced main with origin/main. Result: clean. HEAD: 2a9c0e6
2026-12-12: Human chose option (b) (branch-level epic qualifier; ids stay `US-NNN`). Status todo → in_progress.
2026-12-12: Red: case_deviation_scan_epic_branch on the hook at 2a9c0e6 → `branch 'story/E07-US-007-login' has no story id — skip` rc 0.
2026-12-12: Fixture note: normal packets are discovered only in `epics/E[0-9][0-9]-*`, so the E070 and E7 decoys are bundles (found at any depth); otherwise AC4 would pass without testing the epic compare. Mutation `== "$epic"*` fails the case (E070 bundle joins → several packets).
2026-12-12: shellcheck SC2337 on `printf | grep -q` under pipefail → `[[ =~ ]]`. Green: 4 deviation-scan cases; `validate.sh quick` 36/36 with `ok: shellcheck`; live scan on this repo resolves US-020 (base 2a9c0e6, from workpad HEAD), clean.
2026-12-12: harness-supervise (fresh agent) on 2a9c0e6..632a22d: Declared Files hold, no deviations, red/green, mutation, quick 36/36 with ok: shellcheck, CI and live scan all reproduced; no defects, no ledger row. Two notes acted on: documented that epics are two-digit (normal packets are found only in `epics/E[0-9][0-9]-*`, as harness-check.sh does) and rewrapped the over-long hook header line.
2026-12-12: Status in_progress → human_review. Close-out (Evidence, matrix status, backlog archive, ROADMAP tick) waits for human approval to move to done.
2026-12-12: Human approved in chat. Status human_review → done; Evidence filled, matrix row implemented, backlog item archived, ROADMAP ticked (one commit).
