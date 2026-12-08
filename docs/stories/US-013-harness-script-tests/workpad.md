# US-013 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in execplan.md. -->

**Environment:** `win32-gitbash:F:/Projects/harness-scaffold@81862fe`

## Plan

- [x] 1 Convert the normal packet into the high-risk bundle (AC1–AC7 kept,
  lane B added as AC8–AC11).
- [x] 2 `tests/run.sh` skeleton + AC2 cases, red-first against reverted fixes
  (AC5).
- [x] 3 `scripts/secret-scan.sh` + AC8 cases.
- [x] 4 `scripts/commit-lint.sh` + AC9 cases.
- [x] 5 Skills + manifest + AC10 case; AC3 golden install.
- [x] 6 `.harness/quick`, AC6 comment, AC7 timing.
- [ ] 7 Fresh `harness-supervise`, then TEST_MATRIX, ledger, backlog, ROADMAP.

## Acceptance Criteria

- [x] AC1 runner contract
- [x] AC2 defect cases
- [x] AC3 golden install
- [x] AC4 `.harness/quick` wiring
- [x] AC5 mutation log
- [x] AC6 CRLF comment + ledger
- [x] AC7 timing
- [x] AC8 secret-scan contract
- [x] AC9 commit-lint contract
- [x] AC10 skills + manifest
- [x] AC11 lane B cases

## Validation

- [x] `bash tests/run.sh`: all `ok:`, rc 0
- [x] AC5 mutation runs (below)
- [x] `time bash scripts/validate.sh quick`: green, timed

## Deviations

### D1 — Widen the secret-file pattern beyond the push regex  (status: ratified)
- Planned: the handoff said to move the push step 4 regex into
  `secret-scan.sh` byte-identical.
- Actual / proposed: add the alternative `(^|/)\.env[^/]*$` and keep every
  old alternative, giving the pattern in `design.md`.
- Crosses invariant: the secret-pattern `[INVARIANT]` in the two shipped git
  skills (byte-identical unless the human approves).
- Why: the old regex misses `.envrc`, `.env_local`, `.environment`, which the
  commit step 1 glob `.env*` catches. Using the old regex alone in the commit
  step would weaken it, which is a hard gate.
- Resolution: ratified by the human in chat on 2026-12-08 (chose "Mở rộng
  .env"). The final pattern is a strict superset of the old regex instead of
  the replacement first shown, so the push step stays at least as strict.

### D2 — Fix the CRLF `## Status` parse in harness-check.sh  (status: ratified)
- Planned: the only change to `scripts/harness-check.sh` is the AC6 comment.
- Actual / proposed: in `field_status`, strip a trailing `\r` before matching
  (`{ sub(/\r$/, "") }` as the first awk rule, the same fix `8ea0076` made
  for the manifest parse).
- Crosses invariant: "Stricter only … the only change to `harness-check.sh`
  is the comment in AC6".
- Why: `case_crlf_manifest_and_packet` found a real defect. With an awk that
  keeps `\r` (every non-MSYS awk; MSYS gawk with `BINMODE=3`), the blank line
  `\r` after `## Status` has `NF=1`, so `field_status` returns `\r`, `tr`
  deletes it, and every CRLF packet fails with "'## Status' has no value".
  The fix removes a false failure and weakens no rule.
- Resolution: ratified by the human in chat on 2026-12-08 (chose "Ratify, sửa trong US-013"). Applied; mutation `D2-status-crlf` proves it.

### D3 — Make a repeat `--merge` install leave no backup when CLAUDE.md is current  (status: ratified)
- Planned: `scripts/install-harness.sh` changes only by adding the two
  scripts to the manifest.
- Actual / proposed: in `merge_claude_md`, build the merged file first; if it
  equals the existing `CLAUDE.md`, log `skip CLAUDE.md (managed block
  already current)` and write no backup. Otherwise back up and replace as
  today.
- Crosses invariant: unmarked installer behavior (`[INVARIANT]` by default)
  and the manifest-only change to `install-harness.sh`.
- Why: AC3 requires an idempotent second install. Today every `--merge` run
  rewrites `CLAUDE.md` and leaves a new `.harness-backup/<timestamp>/`, so
  `git status --porcelain` is never empty after a rerun.
- Resolution: ratified by the human in chat on 2026-12-08 (chose "Ratify, sửa trong US-013"). Applied; mutation `D3-idempotent` proves it.

## Notes

- 2026-12-08: Synced main with origin/main. Result: clean. HEAD: 81862fe
- 2026-12-08: MSYS gawk 5.0 strips `\r` on read, so reverting `8ea0076`
  does not fail on Git Bash by itself. `-v BINMODE=3` keeps `\r`; the CRLF
  case uses an awk shim with it (`design.md`).
- 2026-12-08: The CRLF case found a real defect (D2) and the golden install
  found another (D3). Both ratified and fixed.
- 2026-12-08 (AC7): `time bash scripts/validate.sh quick` on Git Bash/Windows:
  real 1m51s (user 38s, sys 2m04s), 18 of 18 cases ok, over the 60 s line.
  Per case, run alone (each includes ~3 s of fixture copy): slowest
  `install_merge_keeps_own_content` 22 s, `install_fresh_and_idempotent` 20 s,
  `crlf_manifest_and_packet` 19 s, `decision_citation` 18 s,
  `manifest_local_only_and_missing` 18 s. The cost is process creation on
  Windows (sys time dominates); each `harness-check.sh` run takes ~8 s even on
  a fixture with no story packets. No case dropped.

## Mutation Log (AC5)

Driver: a scratch script copies the working tree into a temp git repo,
applies one mutation (a reverted fix or a removed rule), and runs
`TESTS_ONLY=<case> bash tests/run.sh`. 2026-12-08 final run at the working
tree of this session: 25 of 25 killed.

- `d2f9157-skip` → `validate_skip_nonzero`: killed. validate.sh integration (hook prints skip, exits 3): expected exit 1, got 0
- `d2f9157-epic` → `epic_packet_missing_status`: killed. harness-check (epic packet without Status): expected exit 1, got 0
- `8ea0076-manifest-crlf` → `crlf_manifest_and_packet`: killed. harness-check (CRLF manifest + CRLF packet, CR-preserving awk): expected exit 0, got 1
- `D2-status-crlf` → `crlf_manifest_and_packet`: killed. harness-check (CRLF manifest + CRLF packet, CR-preserving awk): expected exit 0, got 1
- `452b78e-budget` → `budget_non_numeric`: killed. harness-check (HARNESS_BUDGET_SKILL=abc): expected 1 'warn:' line for the bad value, got 0
- `f6a9d40-citation` → `decision_citation`: killed. harness-check (shipped file cites docs/decisions/0008-*.md): expected exit 1, got 0
- `26c95be-local-only` → `manifest_local_only_and_missing`: killed. harness-check (local-only skill in manifest): expected exit 1, got 0
- `26c95be-missing-skill` → `manifest_local_only_and_missing`: killed. harness-check (new skill not in manifest): expected exit 1, got 0
- `D3-idempotent` → `install_fresh_and_idempotent`: killed. second install run is not idempotent: ?? .harness-backup/
- `AC3-manifest-ships-scripts` → `install_fresh_and_idempotent`: killed. fresh install: scripts/secret-scan.sh not installed
- `AC8-widened-env` → `secret_scan_staged`: killed. secret-scan.sh --staged (.envrc): expected output containing 'FAIL: .envrc matches'
- `AC8-old-env-branch` → `secret_scan_superset_of_old_regex`: killed. secret-scan.sh --staged (app.env, matched by the old push regex): expected output containing 'FAIL: app.env matches'
- `AC8-hit-exit` → `secret_scan_staged`: killed. secret-scan.sh --staged (secret and clean paths): expected exit 1, got 0
- `AC8-empty-range` → `secret_scan_fail_closed`: killed. secret-scan.sh '..HEAD': expected exit 2, got 0
- `AC8-not-a-range` → `secret_scan_fail_closed`: killed. secret-scan.sh 'HEAD': expected exit 2, got 0
- `AC8-unresolvable` → `secret_scan_fail_closed`: killed. secret-scan.sh 'nope..HEAD': expected output containing 'does not resolve'
- `AC8-nothing-staged` → `secret_scan_fail_closed`: killed. secret-scan.sh --staged (nothing staged): expected exit 2, got 0
- `AC9-type` → `commit_lint_type`: killed. commit-lint (type 'update'): expected exit 1, got 0
- `AC9-length-rule` → `commit_lint_length`: killed. commit-lint (73-character subject): expected exit 1, got 0
- `AC9-length-chars-not-bytes` → `commit_lint_length`: killed. commit-lint (72-character subject with multi-byte characters): expected exit 0, got 1
- `AC9-crlf` → `commit_lint_valid`: killed. commit-lint (valid, CRLF, 72-character subject): expected exit 0, got 1
- `AC9-why` → `commit_lint_why`: killed. commit-lint (no Why: line): expected exit 1, got 0
- `AC9-empty-message` → `commit_lint_usage`: killed. commit-lint (empty message): expected exit 2, got 1
- `AC10-commit-skill` → `skills_call_scripts`: killed. harness-git-commit does not call 'bash scripts/secret-scan.sh --staged'
- `AC10-push-skill-pattern-copy` → `skills_call_scripts`: killed. .claude/skills/harness-git-push/SKILL.md carries a copy of the secret-file pattern — point at scripts/secret-scan.sh instead

First run: 23 of 25 killed. Two survivors, both fixed, then rerun (killed above):

- `AC8-unresolvable` survived: the empty-range guard also exits 2 for an
  unresolvable range, so the rev-list guard only adds the precise message.
  The case now asserts "does not resolve".
- `AC9-crlf` survived: MSYS bash drops a trailing CR in `$(...)`, which hid
  the CR before the length count on Git Bash. `commit-lint.sh` now counts
  from `$msg` directly, the same on every platform.

## Confusions

- The handoff placed the commit-time scan in "step 1", which runs before
  staging, when there is nothing to scan. It runs after staging instead
  (`design.md` → Application Flow); the step number is `[FLEX]`.
