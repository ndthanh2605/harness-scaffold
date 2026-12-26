# US-096 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in
     overview.md, design.md, execplan.md and validation.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-096@c878dcf`

## Plan

- [x] 1 Worktree on branch `US-096-pr-mode-protected-main` (orchestrator's name), bundle via `new-story.sh --high-risk`
- [x] 2 `scripts/story-worktree.sh`: git mode, `start <ID> <slug>`, `remove` after a squash/rebase merge
- [x] 3 `scripts/new-story.sh`: git mode, PR-mode messages
- [x] 4 Skills: `harness-git-push` (PR Mode), `harness-git-worktree`, `harness-intake`, `harness-git-land` note
- [x] 5 Docs: `docs/HARNESS.md`, `docs/ADOPTION.md`, `docs/FEATURE_INTAKE.md`, `.harness/README.md`, `scripts/README.md`, `docs/GLOSSARY.md`, `docs/TEST_MATRIX.md`
- [x] 6 Four suite cases registered in `ALL_CASES`
- [ ] 7 Verification (orchestrator's final pass)

## Acceptance Criteria

- [ ] AC1 ff unchanged (`git_mode_absent_is_ff` + existing cases)
- [ ] AC2 unknown value fails closed (`git_mode_unknown_fails_closed`)
- [ ] AC3 new-story in PR mode (`new_story_pr_mode`)
- [ ] AC4 story-worktree in PR mode (`story_worktree_pr_mode`)
- [ ] AC5 docs and skills describe PR mode (diff review)

## Validation

- [ ] `TESTS_ONLY="git_mode_absent_is_ff git_mode_unknown_fails_closed new_story_pr_mode story_worktree_pr_mode" bash tests/run.sh` — the new cases
- [ ] `bash tests/run.sh` — full suite, including the message trace for the new `fail`/`usage` lines
- [ ] `bash scripts/validate.sh quick`

SPEED MODE: no test, lint or validation run in this session; verification is
deferred to one final orchestrator pass.

## Deviations

### D1 — final-pass fix outside Declared Files  (status: ratified)
- Planned: the story changes only its Declared Files.
- Actual / proposed: the Phase 21 final pass fix a984fcc changed `scripts/harness-doctor.sh` to make `scripts/harness-doctor.sh` skip the opt-in file this story's skills name.
- Crosses invariant: Declared Files.
- Why: harness-doctor reported the opt-in file as a missing managed file on every install; 4 of 186 quick cases failed.
- Resolution: ratified by the orchestrator on 2026-12-26 under the user's go-ahead to settle decisions, recorded in the Phase 21 backfill (it was disclosed only in Evidence before).

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-26: L3 approved by the human (backlog item "PR Mode for a Protected Main
  Branch"). Decisions below were made by the orchestrator, or by this agent where
  the orchestrator left them open, under the user's go-ahead to decide open
  choices without asking.
- Decision (orchestrator): mode in one-line `.harness/git-mode`, `ff` | `pr`;
  absent = `ff`; unknown = fail closed naming both values.
- Decision (agent): no `.harness/git-mode.example` and no install-manifest change;
  the setting is documented in `.harness/README.md` and `docs/ADOPTION.md`. The
  `*.example` files are hook scripts to adapt; a one-word setting gains nothing
  from a shipped copy, and a re-install must never set the mode.
- Decision (agent): parser strips blanks and line ends (so `pr\r\n` works);
  anything else, including `PR` and two lines, is refused. The reader is
  duplicated in `new-story.sh` and `story-worktree.sh` (each says the other
  reads by the same rule): `scripts/list-packets.sh` is out of bounds and the
  rule is five lines.
- Decision (orchestrator): no new ID shape; tracker keys in PR mode; neither
  script computes a next number (they never did). Duplicate IDs rely on the
  tracker; the `duplicate-story-id` check stays.
- Decision (agent): fold PR steps into `harness-git-push` as `## PR Mode`
  instead of reviving `harness-git-land` (smaller; no manifest change;
  `harness-git-land` merges the PR itself, which PR mode forbids). Its
  deprecation note now points to PR mode.
- Decision (agent): exact close-out point = one close-out commit after
  `harness-supervise` and before the push that opens (or re-requests) review:
  status `done`, Evidence (`Landed: by the merge of the pull request from
  story/<ID>-<slug>.`), test-matrix row, backlog/roadmap close-out. Reason: a
  push after approval dismisses approvals on hosts with stale-review dismissal,
  and a close-out after the merge would need a second PR. The harness-check
  status gate stays satisfiable because `done` and the backlog/roadmap close
  land in the same commit. Until the merge the PR's state is the story's state.
- Decision (agent): `story-worktree.sh start <ID> <slug>` in PR mode; name from a
  packet on main if any (slug must match), else the story's existing branch,
  else the slug. `## Blocked By` is checked only for a packet on main; a `note:`
  says so.
- Decision (agent): `remove` in PR mode accepts a branch whose tip is not on main
  when `git merge-tree --write-tree <main> <tip>` yields main's tree (a squash or
  rebase merge by the host). git < 2.38 or a conflict refuses (fails closed).
  The case `story_worktree_pr_mode` calls `not_applicable` for the squash step on
  an older git.
- Decision (agent): rework syncs a pushed story branch by merge, never rebase
  (`harness-git-push` PR Mode step 6); the agent never merges, approves or
  enables auto-merge; without `gh` it prints the branch and PR body and asks the
  human to open the PR.
- Open (for the orchestrator): `.claude/skills/harness-git-pull/SKILL.md` step 3
  still says to rebase a `story/*` branch "because it is not pushed before
  merging". In PR mode that is false once the PR is open. Not a declared file,
  so not edited; `harness-git-push` PR Mode step 6 states the override. A
  one-line PR-mode clause in harness-git-pull step 3 would close the gap.
- Open (for US-097): PR mode's gates live in the **Git mode** table under
  `### State Machine` in `docs/HARNESS.md`; a narrow autonomous lane in a PR-mode
  repository should end at the PR (never merge), with its close-out commit as
  above.
- `harness-check.sh` and `list-packets.sh` not touched.

## Backfill review (2026-12-26)

Independent supervise (fresh subagent, read-only): AC1-AC5 met; a984fcc touched `scripts/harness-doctor.sh` outside Declared Files (now D1, ratified). Red-before at c878dcf: `git_mode_unknown_fails_closed`, `new_story_pr_mode`, `story_worktree_pr_mode` failed; `git_mode_absent_is_ff` passed (a regression guard, expected). Current main: 38 passed, 2 n/a over the new and all `new_story_*`/`story_worktree_*` cases. Defects fixed in US-098: a story branch only on origin was ignored (D1); squash detection broke once main moved on and honoured merge drivers (D2, D4); BOM/UTF-16 git-mode files; whitespace inside the word accepted; an empty third argument no longer a usage error. Fixed in US-099: supervise ran before the close-out Evidence (D3); `gh pr view` reused a closed PR (D6); rework merged a stale main. Open for the human (L3): the ID shape refuses tracker keys with digits or underscores in the project key (`R2D2-45`, `MY_PROJ-1`).
