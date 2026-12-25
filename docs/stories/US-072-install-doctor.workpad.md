# US-072 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-072-install-doctor.md. -->

**Environment:** `F:/Projects/harness-scaffold.worktrees/US-072-install-doctor@cacf65b`

## Plan

- [x] 1. Decide where the doctor lives (Notes)
- [x] 2. `scripts/harness-doctor.sh`: hooks, workpads, skills, `--source` drift via the installer's `--update --dry-run`
- [x] 3. Manifest line in `scripts/install-harness.sh`, `.gitattributes` LF line, exec bit in the index
- [x] 4. Docs: `scripts/README.md`, `docs/ADOPTION.md` (Upgrading), `docs/HARNESS.md` (Validation Ladder)
- [x] 5. `tests/run.sh` cases: `doctor_clean_install`, `doctor_lists_problems`, `doctor_cannot_run`, `doctor_drift_from_source`
- [x] 6. `docs/TEST_MATRIX.md` row

## Acceptance Criteria

- [x] AC1 hooks (exec, CRLF, rung expected by an unfinished story) — written, run deferred
- [x] AC2 orphan workpads — written, run deferred
- [x] AC3 skills naming missing files — written, run deferred
- [x] AC4 `--source` drift — written, run deferred
- [x] AC5 read-only, exit 0/1/2 — written, run deferred
- [x] AC6 manifest, LF, exec bit, docs, cases, matrix row

## Validation

- [ ] `TESTS_ONLY="doctor_clean_install doctor_lists_problems doctor_cannot_run doctor_drift_from_source" bash tests/run.sh` — deferred to the final orchestrator pass
- [ ] `shellcheck -x scripts/harness-doctor.sh tests/run.sh` — deferred
- [ ] `bash scripts/harness-check.sh` and `bash scripts/validate.sh quick` — deferred

## Deviations

### D1 — Worktree made with plain git, not `story-worktree.sh start`  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-072` creates the worktree (`harness-git-worktree`).
- Actual / proposed: `git worktree add -b story/US-072-install-doctor ../harness-scaffold.worktrees/US-072-install-doctor main`.
- Crosses invariant: the git workflow skill contract.
- Why: the packet is not on origin yet, so the script refuses to start.
- Resolution: ratified by the orchestrator on 2026-12-25.

### D2 — All verification deferred to one final orchestrator pass  (status: ratified)
- Planned: run the cases, shellcheck, harness-check and the quick rung before human_review.
- Actual / proposed: nothing is run in this session; the orchestrator runs it all once.
- Crosses invariant: the in_progress → human_review gate (validation green).
- Why: another session is timing runs on this machine; every process counts.
- Resolution: ratified by the orchestrator on 2026-12-25.

## Notes

- 2026-12-25: intake inline (normal lane, Phase 13, backlog "No Doctor Command for a
  Broken or Stale Install"). todo → in_progress. Worktree from `main` at cacf65b.
- Decided by the orchestrator's go-ahead: a new shipped `scripts/harness-doctor.sh`.
  - Not `harness-check.sh`: it is the gate on every quick run, so each check added
    there costs every run, and drift needs the harness source, which a consumer repo
    does not hold. A doctor is asked on demand. (US-063 is also cutting processes in
    that file.)
  - Not `install-harness.sh --check`: the installer is not shipped, so a consumer
    cannot run it from inside the repo, and the hook, workpad and skill checks are
    about the repo, not the source. It is also 1100 lines that US-063 is changing.
  - Reuse instead of copy: drift is the installer's own `--update --dry-run`
    (local edits via the full history, out-of-date, missing, retired files), called
    with `--source`; its `create/update/merge/edited/retired` lines become problems.
    The installer gets only one manifest line.
- Decided by the orchestrator's go-ahead: exit 1 = findings, 2 = could not run (the
  convention US-071 proposes). A failed installer run under `--source` is 2.
- Decided by the orchestrator's go-ahead: "a rung configured" means a hook exists,
  or an unfinished story's `## Validation` names `validate.sh <rung>`. Workpads were
  too noisy to scan (they quote old runs); done stories are history.
- Decided by the orchestrator's go-ahead: the tracked exec bit stays harness-check's;
  the doctor checks the working-tree mode and CRLF, which harness-check does not.
- Skill check: backticked paths under `scripts/ docs/ .harness/ .claude/` or a
  skill-relative `references/`; skips placeholders, opt-in hooks (`<path>.example`
  exists) and the scout files. A sweep of this repo's skills found only
  `.harness/deviation-scan` missing, which the `.example` rule covers.
- Not added to `GATE_MESSAGES` in `tests/run.sh`: three `die` lines (cannot find or
  enter a folder) have no case; adding the script there needs UNTESTED entries, and
  the trace runs only in the deferred full pass. Left for the final pass to decide.
- The `--source` drift run makes the installer create one temp file outside the repo
  (its dry-run CLAUDE.md merge); nothing in the repo is written.
- in_progress → human_review.

## Confusions
- 2026-12-25: approved and landed by the orchestrator under the human's go-ahead (speed mode: verification deferred to one final pass). human_review → merging → done.
- 2026-12-25: independent supervise (post-landing): defect found. On a pristine install into an empty consumer repo, harness-doctor.sh exits 1 with a false positive: ".claude/skills/harness-git-worktree/SKILL.md names 'docs/stories/epics/', which does not exist" (expected exit 0, no problem). The four doctor cases pass (4/4) because new_fixture copies this repo, which has docs/stories/epics. Read-only confirmed empirically in a consumer repo (checksums of every file including .git unchanged after a plain run and a --source run). Shipped: manifest line, .gitattributes LF, mode 100755. The three die lines are still not in the GATE_MESSAGES trace (left open in Notes). red-before: n/a (new script); mutation check: deleting the CRLF check, the execplan-workpad loop, or the missing-rung problem each makes doctor_lists_problems FAIL (3/3 killed).
