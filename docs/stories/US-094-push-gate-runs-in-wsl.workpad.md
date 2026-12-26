# US-094 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-094-push-gate-runs-in-wsl.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-094@934d6d5` (branch
`US-094-push-gate-runs-in-wsl`).

## Plan

- [x] 1 Generic opt-in sentence in `harness-git-push` step 2 (AC1)
- [x] 2 Resume Checklist step 1 in `docs/ROADMAP.md` (AC2)
- [x] 3 Working Notes WSL line in `docs/ROADMAP.md` (AC3)
- [x] 4 TEST_MATRIX row, packet and workpad

## Acceptance Criteria

- [x] AC1 shipped skill: default gate kept, generic opt-in added, no repo-only references
- [x] AC2 Resume Checklist step 1
- [x] AC3 Working Notes line
- [x] AC4 no script, hook or test change (by construction; confirm with `git diff --stat main`)

## Validation

Speed mode: no tests, linters or validation scripts were run in this story.
Verification is deferred to one final orchestrator pass.

- [ ] `bash scripts/validate.sh quick` (or `bash scripts/wsl-gate.sh`) — harness-check citations, skill and packet shape
- [ ] `git diff --stat main..US-094-push-gate-runs-in-wsl` — only the declared files

## Decisions

All decided by the orchestrator's subagent under the orchestrator go-ahead (2026-12-26).

- D-a: where the WSL rule lives. `docs/ROADMAP.md` is not in the installer
  manifest, so this repository's rule (`wsl-gate.sh` is the push gate, Git Bash
  quick at phase close, Linux CI stays) goes there: Resume Checklist step 1 and
  the Working Notes line. The shipped `harness-git-push` skill gets only a
  generic, opt-in sentence: a faster equivalent named in the repository's own
  instructions (its `CLAUDE.md` or roadmap) may replace the quick line, only if
  it runs the same rung and fails closed; the full rung still runs where those
  instructions say. Without such an instruction consumers run the block as
  before. It names no script consumers lack (`wsl-gate.sh` is repo-local, not
  shipped) beyond "the same rung run inside WSL on Windows" as an example.
- D-b: only the quick line is replaced; the `.harness/deviation-scan` line of
  step 2 still runs (wsl-gate.sh runs the rung, not the scan).
- D-c: fallback when WSL does not start (`wsl-gate.sh` exits 2): the push gate
  falls back to the Git Bash quick rung, so a push is never ungated.
- D-d: `docs/HARNESS.md` Validation Ladder is left unchanged: it is shipped and
  does not name the push gate's machine-specific form; the skill sentence is
  enough.
- D-e: Working Notes: the WSL run that skips lint (distro without shellcheck or
  tree-sitter-language-pack) is accepted at push time; the phase-close Git Bash
  run and Linux CI (`.github/workflows/quick.yml`) cover lint.

## Deviations

None.

## Notes

- 2026-12-26: implemented in one commit on `US-094-push-gate-runs-in-wsl`; roadmap
  items, backlog status and archive moves left to the orchestrator.

## Backfill review (2026-12-26)

Independent supervise (fresh subagent, read-only): Declared Files match 197e427; AC1-AC4 met. Defects: the shipped faster-gate paragraph counted a run that passed with skipped checks as equivalent, and let the full rung run nowhere when the instruction named no place for it; `scripts/wsl-gate.sh` comment stale. Fixed in US-099.
