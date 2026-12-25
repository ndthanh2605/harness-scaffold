# US-064 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-064-shared-id-top-level-packet.md. -->

**Environment:** `F:/Projects/harness-scaffold.worktrees/US-064-shared-id-top-level-packet@cacf65b`

## Plan

- [x] 1. `.harness/deviation-scan.example`: on a branch without an epic, narrow several
  matches to the single packet outside `docs/stories/epics/`
- [x] 2. `scripts/story-worktree.sh`: `parse_id` with `top-<ID>`; `names_story` and
  `find_packet` honour `TOP`; `## Blocked By` reads `top-<ID>`; messages name `top-<ID>`;
  `remove` always runs `find_packet remove`
- [x] 3. Skill text (`harness-git-worktree`) names `top-<ID>`
- [x] 4. `tests/run.sh`: new `story_worktree_top_level_shared_id`,
  `deviation_scan_top_level_shared_id`; the old bare-ID-removes-top-level expectation in
  `story_worktree_remove_ambiguous_id` moved into the new case, inverted; three message
  expectations updated
- [x] 5. `docs/TEST_MATRIX.md` row

## Acceptance Criteria

- [x] AC1 scan takes the single top-level packet (written; run deferred)
- [x] AC2 `top-<ID>` in start, path, remove, Blocked By (written; run deferred)
- [x] AC3 messages name the qualified forms (written; run deferred)
- [x] AC4 `remove` refuses every ambiguous bare ID (written; run deferred)
- [x] AC5 message cases, skill, matrix row (written; run deferred)

## Validation

- [ ] `TESTS_ONLY="story_worktree_top_level_shared_id deviation_scan_top_level_shared_id story_worktree_remove_ambiguous_id story_worktree_start_errors story_worktree_blocked_by_ids story_worktree_rare_messages" bash tests/run.sh` — deferred to the final orchestrator pass
- [ ] every `story_worktree_*` and `deviation_scan_*` case (each `remove` now reads the packets) — deferred
- [ ] `shellcheck -x scripts/story-worktree.sh .harness/deviation-scan.example tests/run.sh` — deferred
- [ ] `bash scripts/validate.sh quick` (message trace: the new "rename or delete all but one" line) — deferred

## Deviations

### D1 — Worktree made with plain git, not `story-worktree.sh start`  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-064` creates the worktree (`harness-git-worktree`).
- Actual / proposed: `git worktree add -b story/US-064-shared-id-top-level-packet ../harness-scaffold.worktrees/US-064-shared-id-top-level-packet main`.
- Crosses invariant: the git workflow skill contract.
- Why: the packet is not on origin yet, so the script refuses to start.
- Resolution: ratified by the orchestrator on 2026-12-25.

### D2 — No validation run in this session  (status: ratified)
- Planned: run the targeted cases, shellcheck and the quick rung before human_review.
- Actual / proposed: none run; all verification is deferred to one final orchestrator pass.
- Crosses invariant: the Done Definition's validation step.
- Why: another session is timing runs on this machine; every process counts.
- Resolution: ratified by the orchestrator on 2026-12-25.

### D3 — `.claude/skills/harness-git-worktree/SKILL.md` changed  (status: ratified)
- Planned: the orchestrator named `scripts/story-worktree.sh` and `.harness/deviation-scan.example`.
- Actual / proposed: the skill also changes, in two lines, to name `top-<ID>`; it is in
  `## Declared Files`.
- Crosses invariant: the file list given in the task.
- Why: the skill told agents that only `E07-<ID>` qualifies an ID; left as is it would
  hide the new form.
- Resolution: decided by the orchestrator's go-ahead (2026-12-25).

## Notes

- 2026-12-25: intake inline (normal lane, Phase 11 item, backlog "A Top-Level Packet That
  Shares Its ID With an Epic Packet Cannot Be Started"). todo → in_progress. Worktree from
  `main` at cacf65b.
- Decided by the orchestrator's go-ahead: the prefix is literal lowercase `top-` (as the
  backlog suggests). `top-7` stays a plain ID: the regex only takes `top-` as a qualifier
  when an ID follows it.
- Decided by the orchestrator's go-ahead: `## Blocked By` accepts `top-<ID>` too; the
  "several packets" message now tells the human to write it, and a blocker line the
  script cannot read would be a trap.
- Decided by the orchestrator's go-ahead: a bare `start` keeps today's branch lookup
  (no `TOP` after resolving to a top-level packet), so an epic branch left from a packet
  moved out of its epic is still reported with the `git branch -m` fix.
- Decided by the orchestrator's go-ahead: a qualified ID that still matches several
  packets (two top-level packets, or two in one epic) gets its own message, "rename or
  delete all but one there", since suggesting a qualified form would not help.
- `remove` runs `find_packet remove` for every ID: one extra `git ls-tree` on a top-level
  removal. US-063 is cutting process forks in this script; the rebase onto it should keep
  this call (US-065 relies on `remove` refusing every ambiguous ID).
- The scan's message for several packets is unchanged; it still prints when no single
  top-level packet narrows the set.
- in_progress → human_review.

## Confusions

- None.
- 2026-12-25: approved and landed by the orchestrator under the human's go-ahead (speed mode: verification deferred to one final pass). human_review → merging → done.
- 2026-12-25: independent supervise (post-landing): pass — AC1-AC5 met by the diff of 2df8cee; on 67e250b (Windows, Git Bash) `TESTS_JOBS=1` runs of all 35 `story_worktree_*` and `deviation_scan_*` cases passed (mount case n/a), `shellcheck -x` (0.12.0) on the script, the scan and tests/run.sh is clean, `bash scripts/harness-check.sh` passes; the US-063 rebase kept `find_packet remove` in `cmd_remove`; only finding: close-out commit f58afa3 touches `docs/ROADMAP.md`, `docs/HARNESS_BACKLOG.md`, `docs/HARNESS_BACKLOG_ARCHIVE.md`, which Declared Files omits (already in ledger row `closeout-files-undeclared`); red-before: with 2df8cee^ `scripts/story-worktree.sh` and `.harness/deviation-scan.example` in a detached 67e250b worktree, `story_worktree_top_level_shared_id` FAILS ("use the epic-qualified id" instead of "name one: top-US-007, E07-US-007") and `deviation_scan_top_level_shared_id` FAILS (exit 1, "several packets carry id US-007") — 2 of 2 red.
