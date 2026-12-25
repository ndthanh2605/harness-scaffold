# US-080 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-080-no-repo-story-ids.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-080-no-repo-story-ids`

## Plan

- [x] 1. Read the backlog item; list the current citations in manifest sources,
      `SCOUT_FILES` and the `CLAUDE.md` block with a read-only grep.
- [x] 2. Add the rule beside the decision-record rule in `harness-check.sh`.
- [x] 3. Clean the citations: scout skill, `harness-check.sh`, `scripts/README.md`,
      `deviations.sh`, `deviation-scan.example`, `FEATURE_INTAKE.md`, the stories
      README (seed and this repo's copy).
- [x] 4. Document the rule in `docs/HARNESS.md`.
- [x] 5. Add case `story_id_citation` to `tests/run.sh` and `ALL_CASES`.
- [ ] 6. Run the case and a full traced run (deferred to the final pass).

## Acceptance Criteria

- [x] AC1 rule fails on a cited ID in a doc, a script and the `CLAUDE.md` block (written, not run)
- [x] AC2 examples, unshipped file, `CLAUDE.md` outside the block pass (written, not run)
- [x] AC3 shipped files cleaned (read-only grep shows only `US-001`/`US-007`)
- [x] AC4 case in `ALL_CASES`; no message-list entry needed (written, not run)

## Validation

- [ ] `TESTS_ONLY="story_id_citation decision_citation" bash tests/run.sh`
  — verification deferred to the final pass (speed mode)
- [ ] `bash scripts/validate.sh quick` (full run, message trace, shellcheck) — deferred to the final pass

## Deviations

### D1 — Worktree created directly, not by story-worktree.sh  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-080` creates the worktree.
- Actual / proposed: `git worktree add -b story/US-080-no-repo-story-ids ../harness-scaffold.worktrees/US-080-no-repo-story-ids main`.
- Crosses invariant: the git-worktree skill contract (start through the script).
- Why: the packet is not on origin before the work, so `story-worktree.sh start` refuses.
- Resolution: ratified by the orchestrator, 2026-12-25.

## Notes

- 2026-12-25: decisions.
  - Allowlist `US-001` and `US-007` only. The current shipped text used those two
    widely; the one-offs (`US-011` in `deviation-scan.example`, `US-012` in the
    stories README, `US-014` in `FEATURE_INTAKE.md`) moved to `US-007`, and
    "US-01 ≠ US-010" became "a prefix of a longer one (E07 ≠ E070, and the same
    for IDs)". Real IDs `US-010`..`US-014` would otherwise pass as examples.
  - Pattern matches any digit count (`US-[0-9]+`), not exactly three, so a
    four-digit future ID is caught too; a 4-digit form of an example (`US-0070`)
    is not an example and fails.
  - Source-repo only: placed inside `[ -f scripts/install-harness.sh ]`, like the
    decision rule; a consumer's copies of shipped files may name its own stories.
  - `SCOUT_FILES` scanned as well: they ship with `--with-scout` (both clean).
  - The `CLAUDE.md` scan reuses `cb`/`ce` from the decision rule, guarded by
    `[ -f CLAUDE.md ]` so they are set.
  - `docs/stories/README.md` (this repo's copy of the seed) updated with the seed,
    although it does not ship, to keep the two equal.
  - Backlog item left `proposed`: an `implemented (US-080)` status would fail the
    closure-claim rule until the story is done.
  - US-079 runs in parallel on `scripts/*.sh` comments and `scripts/README.md`:
    edits here are limited to the lines that cited an ID.
- Unverified risks for the final pass: no other case writes a non-example ID into
  a shipped fixture file (a grep of `tests/run.sh` found none); the message
  trace sees the new `viol` line fired by `story_id_citation`.
- Speed mode: no test, shellcheck or validate run in this story.

## Confusions

- 2026-12-25: landed on main by the orchestrator; deferred verification ran in the final `validate.sh quick` pass; packet set to done.
