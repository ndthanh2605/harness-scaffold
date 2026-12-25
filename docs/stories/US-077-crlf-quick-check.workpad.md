# US-077 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-077-crlf-quick-check.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-077-crlf-quick-check`

## Plan

- [x] 1. Check the index for CRLF files (`git ls-files --eol`).
- [x] 2. Add `/docs/**/*.md text eol=lf` to the repo-local part of `.gitattributes`.
- [x] 3. Add `case_no_committed_crlf` to `tests/run.sh` and `ALL_CASES`.
- [ ] 4. Run the quick rung (deferred to the final pass).

## Acceptance Criteria

- [x] AC1 case fails on CRLF in the index outside `<ID>-artifacts/` (written, not run)
- [x] AC2 `.gitattributes` docs rule, proven in the case fixture (written, not run)
- [x] AC3 no tracked CRLF file outside the allowlist today (`git ls-files --eol`)

## Validation

- [ ] `bash scripts/validate.sh quick` — verification deferred to the final pass (speed mode)

## Deviations

### D1 — Worktree created directly, not by story-worktree.sh  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-077` creates the worktree.
- Actual / proposed: `git worktree add -b story/US-077-crlf-quick-check ../harness-scaffold.worktrees/US-077-crlf-quick-check main`.
- Crosses invariant: the git-worktree skill contract (start through the script).
- Why: the packet is not on origin before the work, so `story-worktree.sh start` refuses.
- Resolution: ratified by the orchestrator, 2026-12-25.

## Notes

- 2026-12-25: `git ls-files --eol` showed no `i/crlf`; `i/mixed` only in two US-055
  run captures, which keep captured output byte for byte, so they are allowlisted
  instead of normalized. No file needed normalizing.
- Speed mode: no test, shellcheck or validate run in this story.

## Confusions

- 2026-12-25: landed on main by the orchestrator; deferred verification ran in the final `validate.sh quick` pass; packet set to done.

## Backfill review (2026-12-25)

Independent post-landing review of `3f8296b` (parent `0a6e14e`) on `main` =
`091d101`. Rubric: `.claude/skills/harness-supervise/SKILL.md` Steps 1-5.

**Red-before.** Throwaway detached worktree at `0a6e14e`, `tests/run.sh` and
`tests/script-conventions.sh` copied from `main`:
`TESTS_JOBS=1 TESTS_ONLY="no_committed_crlf" bash tests/run.sh`

- `FAIL: no_committed_crlf: fixture: expected only notes.txt with CRLF in the index (docs/a/b.md stored with LF, the artifacts capture allowed), got: docs/a/b.md notes.txt`
- `tests/run.sh: 1 of 1 case(s) failed.`

Red because the old `.gitattributes` has no `/docs/**/*.md text eol=lf`; the
detector is new in the test, so it cannot be red on its own.

**Green on main** (`091d101`): `ok: no_committed_crlf`; `tests/run.sh: all 5 case(s) passed.`
`git ls-files --eol` on `main`: only `i/mixed` are the two
`docs/stories/US-055-artifacts/runs/Q{2,4}-nohook.json` captures (allowlisted, not
`.md`, so the new attribute does not dirty them); `git status` clean.

**Declared Files.** All five touched files are declared. Deviation D1 ratified; no
deviation records that nothing was run (US-074 recorded it as D2).

**Acceptance criteria.** AC1-AC3 met. `run.sh` sets `pipefail` (line 22), so a failing
`git ls-files` fails the case instead of passing empty; the template repo sets
`core.autocrlf false` (line 49), so the fixture holds on a Windows machine with
`autocrlf=true`. The push skill runs `validate.sh quick` after the commit, so a CRLF
commit is caught before it is pushed.

### Findings

1. **should-fix (evidence)** — `docs/stories/US-077-crlf-quick-check.md:110`
   (`## Evidence`) still reads "not run here: verification deferred"; the packet is
   `done`. Fix: point it at this section.
2. **nit** — `tests/run.sh:242`: `$2 !~ /-artifacts[/]/` exempts any path with
   `-artifacts/` anywhere, wider than AC1's "a story's `<ID>-artifacts/` folder".
   Failure scenario: `tools/build-artifacts/env.sh` committed with CRLF passes the case.
   Fix: anchor it, e.g. `(^|/)[A-Z]+-[0-9]+-artifacts/`. Allowlist shape is `[FLEX]`.
3. **nit** — `i/crlf` comes from content, not attributes: a file kept CRLF on purpose
   with `-text` in `.gitattributes` (a CRLF test fixture) fails the case, and its hint
   says to convert it to LF, which would destroy the fixture. None exists today.

Recommendation: 1 fix now with the packet note; 2 and 3 backlog or accept.

### Decisions

- Finding 1 — decided by the orchestrator: fix now; `## Evidence` and the matrix row point at this section.
- Finding 2 — decided by the orchestrator: backlog ("Small Edges Left by the Phase 14–15 Backfill Review").
