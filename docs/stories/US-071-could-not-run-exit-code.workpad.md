# US-071 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-071-could-not-run-exit-code.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-071-could-not-run-exit-code@cacf65b`

## Plan

- [x] 1. `scripts/harness-check.sh`: `cd "$ROOT" || exit 2`; header states 0/1/2
- [x] 2. `scripts/validate.sh`: `cannot_run` (exit 2) for cd, usage, unknown rung,
  not configured, not executable; hook exit 2/126/127 → "could not run", exit 2;
  `quick` exits 1 when either part found problems, else 2; header states the contract
- [x] 3. `tests/run.sh`: new `case_validate_could_not_run_exit_code`; existing
  validate cases expect 2 where the contract changed; `cannot_run` added to the
  validate.sh entry of `GATE_MESSAGES`
- [x] 4. `docs/HARNESS.md` Validation Ladder **Exit codes** paragraph; `.harness/README.md`
- [x] 5. `docs/TEST_MATRIX.md` row

## Acceptance Criteria

- [x] AC1 harness-check exits 2 when it cannot cd (written, not run)
- [x] AC2 validate.sh exit 2 cases (written, not run)
- [x] AC3 quick precedence (written, not run)
- [x] AC4 docs and headers
- [x] AC5 case, updated cases, message trace, matrix row (written, not run)

## Validation

- [ ] `TESTS_ONLY="validate_could_not_run_exit_code validate_quick_hook_fails_and_usage validate_hook_not_executable validate_skip_reason validate_quick_reports_both" bash tests/run.sh` — deferred to the final orchestrator pass
- [ ] full `bash tests/run.sh` (message trace sees each `cannot_run` line) — deferred
- [ ] `shellcheck -x scripts/validate.sh scripts/harness-check.sh tests/run.sh` — deferred
- [ ] `bash scripts/harness-check.sh` and `bash scripts/validate.sh quick` — deferred

## Deviations

### D1 — Worktree made with plain git, not `story-worktree.sh start`  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-071` creates the worktree (`harness-git-worktree`).
- Actual / proposed: `git worktree add -b story/US-071-could-not-run-exit-code ../harness-scaffold.worktrees/US-071-could-not-run-exit-code main`.
- Crosses invariant: the git workflow skill contract.
- Why: the packet is not on origin yet, so the script refuses to start.
- Resolution: ratified by the orchestrator on 2026-12-25 (speed mode the human approved).

### D2 — No validation run in this session  (status: ratified)
- Planned: run the targeted cases, shellcheck and the quick rung before human_review.
- Actual / proposed: nothing run; all verification in one final orchestrator pass.
- Crosses invariant: an AC's proof method (timing of the proof, not its kind).
- Why: another session is timing runs on this machine and every process counts.
- Resolution: ratified by the orchestrator on 2026-12-25.

## Notes

- 2026-12-25: intake done inline (normal lane, Phase 13 item, backlog "Checks Use One
  Exit Code for "Found Problems" and "Could Not Run""). todo → in_progress. Worktree
  from `main` at cacf65b.
- Decided by the orchestrator's go-ahead: 1 stays "found problems", 2 is "could not
  run"; `--json` is out of scope (follow-up recorded in the packet's Harness Delta).
- Decided by the orchestrator's go-ahead: a hook's exit 2 is propagated as "could not
  run" (the documented hook contract), plus 126/127 from the shell; any other non-zero
  hook code is a finding. "Not configured" and "not executable" are "could not run".
- Decided by the orchestrator's go-ahead: in `quick`, a finding in either part wins
  (exit 1) over "could not run" in the other — retrying setup cannot clear a real
  finding, so 1 is the more useful signal.
- `secret-scan.sh`, `commit-lint.sh`, `deviations.sh` already exit 2 on usage errors;
  unchanged, only named in the HARNESS.md contract.
- Fixed in passing: a hook that itself exited 127 was reported as "not configured";
  the absent-hook branch now also requires `HOOK_ERROR` to be empty.
- harness-check.sh diff kept to the header comment and the `cd` line, for the rebase
  onto US-063.
- in_progress → human_review.

## Confusions
- 2026-12-25: approved and landed by the orchestrator under the human's go-ahead (speed mode: verification deferred to one final pass). human_review → merging → done.
- 2026-12-25: independent supervise (post-landing): pass, one compatibility concern for the human. Reran validate_could_not_run_exit_code, validate_quick_hook_fails_and_usage, validate_hook_not_executable, validate_skip_reason, validate_quick_reports_both: ok; shellcheck clean; harness-check green. Exit 1 still means findings in harness-check.sh and validate.sh, so non-zero callers are unaffected. Concern: a consumer hook whose tool exits 2 for real findings (GNU make on a failed recipe, diff, grep) is now reported as "could not run ... fix a missing tool" with exit 2; the shipped .example hooks do not tell authors to map such a 2 to 1. red-before: validate_could_not_run_exit_code FAILs with scripts/validate.sh and scripts/harness-check.sh from 6ed3b41^ (hook exits 2: expected exit 2, got 1).
