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

## Backfill review (2026-12-25)

Independent post-landing review of `656507d` (parent `7f4a39b`) on `main` =
`091d101`. Rubric: `.claude/skills/harness-supervise/SKILL.md` Steps 1-5.

**Red-before.** Throwaway detached worktree at `7f4a39b`, `tests/run.sh` and
`tests/script-conventions.sh` copied from `main`:
`TESTS_JOBS=1 TESTS_ONLY="story_id_citation" bash tests/run.sh`

- `FAIL: story_id_citation: harness-check (shipped doc cites US-048): expected exit 1, got 0; output:  ok: harness-check passed — 0 story packet(s) validated, no violations.`
- `tests/run.sh: 1 of 1 case(s) failed.`

**Green on main** (`091d101`): `ok: story_id_citation`; `tests/run.sh: all 5 case(s) passed.`

**Declared Files.** All 13 touched files are declared. Deviation D1 ratified.

**Acceptance criteria.** AC1-AC4 met: manifest doc, manifest script
(`scripts/list-packets.sh`) and the `CLAUDE.md` block fail; `US-001`, `E07-US-007`,
`BUS-123`, an unshipped file and `CLAUDE.md` outside the block pass. The rule sits
inside the `[ -f scripts/install-harness.sh ]` block (invariant kept).
`global-skills/harness-install/SKILL.md:27` still cites `US-008`, but that skill is
maintainer-only and not installed by the manifest, so it is out of scope.

### Findings

1. **should-fix (coverage)** — `scripts/harness-check.sh:482`: the Product Contract
   and `docs/HARNESS.md` say the rule also covers `SCOUT_FILES`
   (`scripts/scout-hook.sh`, `scripts/scout-enrich.py`), but `story_id_citation`
   never plants an ID in one. Failure scenario: dropping `"${scout_files[@]:-}"` from
   that loop keeps every case green, and a `US-<n>` added to `scout-hook.sh` would ship
   with `--with-scout`. Fix: one more step in the case that appends `# US-048` to
   `scripts/scout-hook.sh` in the fixture and expects exit 1.
2. **should-fix (evidence)** — `docs/stories/US-080-no-repo-story-ids.md:126`
   (`## Evidence`) still reads "Not run here: verification deferred"; the packet is
   `done`. Fix: point it at this section.
3. **nit** — `scripts/harness-check.sh:489`: `done < <(grep -HnoE ...)` discards
   grep's exit code, so an unreadable shipped file (grep exit 2) passes the rule
   silently. Same shape as the decision rule above it; accept or fix both together.
4. **nit** — `scripts/harness-check.sh:474`: the allowlist also lets this repo's real
   `US-001`/`US-007` through, and `(^|[^[:alnum:]_])US-[0-9]+` flags tokens such as
   `en-US-2024`. Neither occurs today; by design per Design Notes.

Recommendation: 1 and 2 fix now (test-only and docs-only); 3 and 4 accept.

### Decisions

- Finding 1 — decided by the orchestrator: fix now; `story_id_citation` plants `US-048` in `scripts/scout-hook.sh` and expects exit 1 (it fails when the rule drops `scout_files`).
- Finding 2 — decided by the orchestrator: fix now; `## Evidence` and the matrix row point at this section.
- Finding 3 — decided by the orchestrator: backlog ("Small Edges Left by the Phase 14–15 Backfill Review").
