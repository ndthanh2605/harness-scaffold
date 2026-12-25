# US-079 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-079-script-conventions-check.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-079-script-conventions-check`

## Plan

- [x] 1. Read the backlog item; list the copied comments and the violations.
- [x] 2. Write `tests/script-conventions.sh` (process and bash 3.2 checks).
- [x] 3. Run it from `.harness/quick`; add it to the shellcheck list.
- [x] 4. Fix the `$(dirname "$0")` root lookups; replace the copied comments with
      one pointer line; state the conventions in `scripts/README.md`.
- [x] 5. Case `script_conventions`, `ALL_CASES`, `GATE_MESSAGES`, trace hook.
- [ ] 6. Run the case and a full traced run (deferred to the final pass).

## Acceptance Criteria

- [x] AC1 the check (written, not run)
- [x] AC2 quick rung runs it (written, not run)
- [x] AC3 violations fixed
- [x] AC4 one statement, pointer lines
- [x] AC5 case and message trace (written, not run)

## Validation

- [ ] `TESTS_ONLY="script_conventions" bash tests/run.sh` — verification deferred to the final pass (speed mode)
- [ ] `bash scripts/validate.sh quick` (full run, message trace, shellcheck) — deferred to the final pass

## Deviations

### D1 — Worktree created directly, not by story-worktree.sh  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-079` creates the worktree.
- Actual / proposed: `git worktree add -b story/US-079-script-conventions-check ../harness-scaffold.worktrees/US-079-script-conventions-check main`.
- Crosses invariant: the git-worktree skill contract (start through the script).
- Why: the packet is not on origin before the work, so `story-worktree.sh start` refuses.
- Resolution: ratified by the orchestrator, 2026-12-25.

## Notes

- 2026-12-25: decisions.
  - The check lives in `tests/script-conventions.sh` (repo-local, never
    installed), not inline in `.harness/quick`, so a case can run it on a fixture.
  - The claim marker is the exact line `# Shell conventions: scripts/README.md (bash 3.2).`;
    it doubles as the one-line pointer. `harness-check.sh` (no claim) points with
    `Shell conventions: scripts/README.md.`, a one-comment-line edit for the
    sibling story's rebase.
  - Scope: `scripts/*.sh` and `.harness/*.example` for both checks (the
    deviation-scan template ships and had the same fork). Comment lines are
    skipped; heredoc text is not (none hits today).
  - Root lookup: the `case "$0" in */*) cd "${0%/*}/.." ;; *) cd .. ;; esac`
    form that `list-packets.sh` and `story-worktree.sh` use; `ROOT` was assigned
    but unused afterwards in four files, so it is dropped there.
  - `harness-doctor.sh`: the separate `cd "$ROOT" || die "cannot enter $ROOT"` is
    gone (the case line enters the root), so its `UNTESTED_MESSAGES` entry is
    removed; "cannot find the repository root" stays on the new line.
  - The installer gets the claim line (its comment already says it runs under
    macOS bash 3.2); a scan found no bash 4 syntax in it or the other claimed files.
  - `tests/run.sh` comments about process cost stay: repo-local, not shipped.
  - Backlog item status left `proposed`; the landing step updates it.
- Unverified risks for the final pass: the fixture's expected finding count (20);
  that no ERE in the pattern table is rejected by a grep (`[[][^]]*[]]`); that
  shellcheck is clean on the new script.
- Speed mode: no test, shellcheck or validate run in this story.

## Confusions

- 2026-12-25: landed on main by the orchestrator; deferred verification ran in the final `validate.sh quick` pass; packet set to done.
