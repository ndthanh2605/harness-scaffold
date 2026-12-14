# US-025 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-025.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold@c6a6a4f`

## Plan

- [x] 1. `scripts/validate.sh`: collect `^skip:` lines from a hook's captured
  output in `run_hook`; end a passing rung with `passed with N skipped
  check(s)` plus one `skipped: <line>` each, or the unchanged `passed` line.
- [x] 2. `tests/run.sh`: cases for AC1 (quick + a non-quick rung), AC2, AC4;
  register them in `ALL_CASES`; prove each is killed (see D1).
- [x] 3. Docs: `.harness/README.md`, `docs/HARNESS.md` → `## Validation Ladder`.
- [x] 4. AC6 integration run on this repo, shellcheck hidden and on `PATH`.
- [x] 5. `docs/TEST_MATRIX.md` row (done); supervise; human_review.

## Acceptance Criteria

- [x] AC1 `skip:` line + exit 0 → exit 0, `passed with N skipped check(s)`, names each
- [x] AC2 no `skip:` line → unchanged `passed` line
- [x] AC3 whole-rung `skip` opt-out unchanged (`validate_skip_nonzero` ok)
- [x] AC4 `skip:` line + non-zero exit → still fails
- [x] AC5 convention stated in `.harness/README.md` and `docs/HARNESS.md`
- [x] AC6 this repo: shellcheck hidden → 1 skipped check; on `PATH` → plain `passed`

## Validation

- [x] `bash scripts/validate.sh quick` — 40 cases, harness-check, shellcheck clean
- [x] mutation runs of the new cases — each killed (see Notes, D1)
- [x] AC6 runs recorded below

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — AC2/AC4 cases are proved by mutation, not by revert  (status: ratified)
- Planned: Validation → Unit: "Each new case fails when the `validate.sh`
  change is reverted."
- Actual / proposed: only `validate_skip_line_counted` (AC1) fails on revert
  (mutation M0). `validate_no_skip_line` (AC2) and `validate_skip_line_fails`
  (AC4) guard behavior the old script already had, so they pass on revert by
  design. They are proved instead by a mutation that breaks the guarded rule:
  M1 (always print `passed with`) kills AC2's case; M2 (a `skip:` line returns
  0) kills AC4's case.
- Crosses invariant: an AC's proof method (unmarked text defaults to
  `[INVARIANT]`).
- Why: the plan's wording assumed every case tests new behavior; AC2 and AC4
  are regression guards for the `[INVARIANT]`s on the plain line and exit codes.
- Resolution: ratified by the human in chat on 2026-12-14 ("ratify D1 di").

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-14: Human approved the story in chat ("duyet"); todo → in_progress.
- 2026-12-14: Synced main with origin/main. Result: clean. HEAD: c6a6a4f
- 2026-12-14: TDD red: before the `validate.sh` change,
  `validate_skip_line_counted` failed (got `=== validate:integration passed ===`);
  the other three validate cases passed.
- 2026-12-14: Mutations of `scripts/validate.sh` (file restored after each):
  M0 skip lines never collected → `validate_skip_line_counted` FAIL;
  M1 `passed with` always printed → `validate_no_skip_line` FAIL;
  M2 `[ -n "$SKIPPED" ] && return 0` before `return "$rc"` →
  `validate_skip_line_fails` FAIL (expected exit 1, got 0). A first M2 attempt
  wrote a literal `\&\&` and so changed nothing; it was rerun correctly.
- 2026-12-14: AC6 on this repo, both runs exit 0, 40 cases:
  shellcheck hidden (this session's PATH lacks it) → `skip: shellcheck not
  installed (...)`, `=== validate:quick passed with 1 skipped check(s) ===`,
  `skipped: skip: shellcheck not installed (install it to lint shell gates)`;
  winget folder prepended → `ok: shellcheck: shell gates clean`,
  `=== validate:quick passed ===`.
- 2026-12-14: harness-supervise (fresh subagent) on `c6a6a4f..3ece477`:
  Declared Files match (8 of 8); the four validate cases, the revert run, M0,
  M1, M2 and both AC6 runs reproduced; evidence substantiated; no ledger row.
  Needs a decision: D1 (since ratified) and the Linux CI row, which can only
  be checked after push.
- 2026-12-14: D1 ratified by the human; in_progress → human_review.
- 2026-12-14: Human approved `3ece477` and `c3705ba` in chat ("duyet");
  human_review → merging.
- 2026-12-14: Pushed c6a6a4f..49d4d2f; Linux CI run 49199391289 green;
  merging → done.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
