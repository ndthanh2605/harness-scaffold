# US-059 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-059-ci-lint-and-pack-gaps.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-059-ci-lint-and-pack-gaps@0528399`

HEAD: 0528399

## Plan

- [x] 1. `.harness/quick`: `SHELLCHECK_PIN="0.12.0"`; after the suite, a `skip:` line
  when the local version differs from the pin (lint still runs)
- [x] 2. `quick.yml`: a step that reads the pin from `.harness/quick`, downloads the
  release tarball, checks its SHA-256, and prepends it to `PATH` (before "Tool versions")
- [x] 3. `quick.yml`: replace the `n/a: scout_` grep with a deny-by-default check
  (allowlist of reasons: "junctions exist only on Windows")
- [x] 4. Prove AC2 (stub shellcheck, scratch copy of the hook) and AC3 (check run on
  the recorded log of run 51718673266 and on a fabricated log)
- [x] 5. TEST_MATRIX row; ROADMAP Working Notes bullet

## Acceptance Criteria

- [x] AC1 one pin in `.harness/quick`; CI downloads it, checks SHA-256, prints it
- [x] AC2 local version mismatch is a `skip:` line, not a failure
- [x] AC3 CI fails on any non-allowlisted `n/a` reason
- [x] AC4 matrix row, Working Notes; backlog/ROADMAP tick/archive in the `done` commit

## Validation

Full validation (`validate.sh quick`) is deferred to one final orchestrator pass
(user's speed-mode instruction); only targeted checks run here.

- [x] shellcheck 0.12.0 on `.harness/quick` (clean, before the version-parse tweak)
- [x] AC2 scratch run, AC3 check runs
- [ ] `bash scripts/harness-check.sh` — skipped (D3)

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — Worktree made with plain git  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-059` makes the worktree.
- Actual / proposed: `git worktree add -b story/US-059-ci-lint-and-pack-gaps ../harness-scaffold.worktrees/US-059-ci-lint-and-pack-gaps main`.
- Crosses invariant: the git workflow contract (`harness-git-worktree`).
- Why: the packet is not on `origin` yet, so `story-worktree.sh start` refuses.
- Resolution: ratified by the orchestrator (speed-mode run of 2026-12-25).

### D2 — No full validation rung in this story  (status: ratified)
- Planned: `bash scripts/validate.sh quick` before `human_review`.
- Actual / proposed: targeted checks only; the full rung runs once in the
  orchestrator's final pass.
- Crosses invariant: Done Definition (validation run).
- Why: the user asked for speed; quick takes 8+ min and leaks kernel handles on
  this machine.
- Resolution: ratified by the orchestrator under the user's instruction of 2026-12-25.

### D3 — No verification after the orchestrator's max-speed update  (status: ratified)
- Planned: shellcheck and `harness-check.sh` at the end.
- Actual / proposed: the last edit to `.harness/quick` (an unknown `--version` output
  gives an empty version, not the first word) was not rerun or linted; no
  `harness-check.sh` run.
- Crosses invariant: Done Definition (validation run).
- Why: orchestrator update of 2026-12-25 under the user's request: skip every verify step.
- Resolution: ratified by the orchestrator; verification deferred to the final orchestrator pass.

## Notes

- 2026-12-25: intake: normal lane (roadmap). Worktree from `main` at 0528399 (D1).
  CI run 51718673266 shows shellcheck 0.11.0 and two `n/a` lines, both "junctions
  exist only on Windows". Local machine: 0.12.0. Decided by the orchestrator's
  go-ahead: pin 0.12.0; deny-by-default `n/a` check by reason instead of renaming
  the case or listing pack cases by name. SHA-256 of
  `shellcheck-v0.12.0.linux.x86_64.tar.xz` = `28827970d4166f58329182a0593f506ea54b40e34f18414ff43392baff9dc754`,
  matching the release asset digest from `gh api`. todo → in_progress.


- 2026-12-25: implemented: pin in `.harness/quick`, "Pinned shellcheck" step, deny-by-default `n/a` check. AC2/AC3 scratch runs as in the packet Evidence. Verification deferred to the final orchestrator pass. in_progress → human_review.

- 2026-12-25: independent supervise (post-landing): clean. Declared Files cover every file of 146ec5b, f7fdeba and 55a9c3b; D1-D3 ratified; shellcheck 0.12.0 clean on every gated file; `harness-check.sh` passed (72 packets). AC2 rerun on the final hook (after the D3 version-parse edit) with a stub shellcheck: 0.11.0 prints the `skip:` line, rc 0; 0.12.0 prints none; an unparseable `--version` prints `skip: shellcheck of unknown version ...`, rc 0. AC3 check rerun: passes on the run 51737181687 log (two junction `n/a`) and on a `skipped: n/a:` line, fails naming `n/a: python_streams_code_page: ...`. CI run 51737181687 (67e250b, first run after the push) green: `Pinned shellcheck` sha256 OK, `Tool versions` prints `version: 0.12.0`, `ok: shellcheck: shell gates clean`, no version skip. red-before: no `tests/run.sh` case (CI workflow); the old check `grep 'n/a: scout_'` passes the fabricated `python_streams_code_page` n/a log (misses it), and run 51718673266 (before) prints `version: 0.11.0`; the scratch proofs are adequate.

## Confusions
- 2026-12-25: approved and landed by the orchestrator under the human's go-ahead (speed mode: verification deferred to one final pass). human_review → merging → done.
