# US-091 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-091-slow-story-worktree-cases.md. -->

**Environment:** `win10:F:/Projects/harness-scaffold.worktrees/US-091@e0bee24` (tests in WSL Debian clone `~/w-US-091`)

## Plan

- [x] Profile the eight cases (WSL strace, per case and per story-worktree.sh launch).
- [x] story-worktree.sh: origin refs in one for-each-ref; blockers' statuses in one cat-file + one awk; remove: tip from find_branch, one rev-parse for top/git dir/MERGE_AUTOSTASH.
- [x] Case bodies: one packet per probed state where states are independent; fewer helper processes.
- [x] Cover the new fallbacks; run changed cases with the old and new script; full suite in WSL.

## Acceptance Criteria

- [x] AC1 origin refs read once (fallbacks: `story_worktree_start_origin_head`).
- [x] AC2 blocker statuses batched (fallbacks: `story_worktree_blocked_by_ids`).
- [x] AC3 remove: tip and rev-parse merged (`story_worktree_remove`, `_checks_first`, `_hidden_work`, `_rare_messages`).
- [x] AC4 case bodies (assertion map below).
- [x] AC5 new fallback assertions pass with the old and the new script.
- [x] AC6 counts below; suite, shellcheck, conventions, harness-check green.

## Validation

- [x] WSL `bash tests/run.sh` (full): 167 passed, 12 n/a, rc 0.
- [x] WSL: the six changed cases (`start_origin_head`, `blocked_by_ids`, `blocked_by_format`, `top_level_shared_id`, `remove_scan_fails`, `remove_checks_first`) pass with the new tests/run.sh against the old story-worktree.sh (HEAD e0bee24) and the new one.
- [x] Git Bash: `shellcheck -x scripts/story-worktree.sh scripts/list-packets.sh`, `shellcheck tests/run.sh` clean; `bash tests/script-conventions.sh` ok; `bash scripts/harness-check.sh` ok.

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

None.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-26: decided by the orchestrator's delegate: scope as in the task; no new case (the fallbacks are asserted inside existing case bodies, so ALL_CASES/driver and TEST_MATRIX stay untouched).

### Process creations (WSL strace, forks + execs; single-case runs, `TESTS_ONLY=<case>`, include that run's own setup)

| case | before (e0bee24) | after |
| --- | --- | --- |
| story_worktree_blocked_by_format | 869 + 894 = 1,763 | 446 + 526 = 972 |
| story_worktree_remove_scan_fails | 245 + 290 = 535 | 208 + 231 = 439 |
| story_worktree_blocked_by_ids | 267 + 270 = 537 | 237 + 264 = 501 (2 launches added) |
| story_worktree_remove_checks_first | 312 + 371 = 683 | 272 + 298 = 570 |
| story_worktree_start_blocked | 210 + 198 = 408 | 182 + 166 = 348 |
| story_worktree_rare_messages | 271 + 416 = 687 | 239 + 330 = 569 |
| story_worktree_remove_hidden_work | 199 + 244 = 443 | 181 + 202 = 383 |
| story_worktree_top_level_shared_id | 280 + 319 = 599 | 237 + 252 = 489 |
| sum of the eight | 5,655 | 4,271 (-1,384) |
| story_worktree_start_origin_head | 154 + 163 = 317 | 180 + 197 = 377 (2 launches added) |

Full `bash tests/run.sh` under strace: main e0bee24 11,459 forks + 11,730 execs = 23,189; branch 10,591 + 11,028 = 21,619 (-1,570, with the added assertions).

Per story-worktree.sh launch: `start` 17 → 13 processes when the packet has blockers
(plus 3 per blocker before, 0 now beyond one cat-file + one awk), `remove` 19 → 15.

### Where each assertion went

- `story_worktree_blocked_by_format`: each former push of US-105 is now its own packet, all pushed in one commit, and each start targets it; the assertions are the same, in the same order, with the ID in the label and in the two messages that name the packet:
  every format → US-201; ID not first → US-202 (message now names `US-202-b`); prose line → US-203; `## Blocked by` → US-204; story.md shipped/blocked → US-205/US-206; execplan.md shipped/blocked → US-207/US-208 (the `## Blocked By` presence check per template is kept, done with builtins instead of grep; sed/awk rewrite done with builtins); None/comments/fenced → US-209; upstream vendor → US-210; fence inside → US-211; fence left open → US-212; fence open before section (both expect_out) → US-213; open fence without section → US-214; two spaces → US-215; tabs → US-216; six look-alike shapes → US-217..US-222 (3 assertions each); comment left open → US-223; `;` split → US-224.
- `story_worktree_blocked_by_ids`: unknown blocker + shim `show` failure stay on US-105; the ambiguous blocker moves to US-107 (`- US-103`); the high-risk bundle stays US-106; the E02/bundle sequence moves to US-108 (`- E02-US-103`, `- US-102`): blocked by US-102, then done. US-105/US-107/US-106 share one push; E02 done + US-108 one push; US-102 done one push. Added: cat-file failure gives the same answer; cat-file and a blocker's `git show` failing gives the `## Blocked By ... lists US-102` message (covers the fallback's fail line for the message trace).
- `story_worktree_top_level_shared_id`: US-105 (`- top-US-007`) is pushed with US-007-top at the start instead of before its start; no earlier start reads it. Assertions unchanged.
- `story_worktree_remove_scan_fails`: same three (four on Windows) runs and assertions; stand-ins made with one mkdir, one chmod, real paths from `hash`/`BASH_CMDS` instead of `$(command -v)`.
- `story_worktree_remove_checks_first`: `$(cat autostash)` → `read`; nothing else changed.
- `story_worktree_start_origin_head`: added two runs (annotated tag on origin/HEAD; local branch `origin/trunk`), both pass with the old script too.
- `start_blocked`, `rare_messages`, `remove_hidden_work`: bodies unchanged; their states are sequential (each step changes what the next sees), so they gain only from the script.

### Requests to US-092 (helpers/fixtures; not changed here)

- `push_packet`/fixture origins: local push runs `git maintenance run --auto` on the receiving side (2 processes per push) because git clears `GIT_CONFIG_COUNT` for the local transport; setting `maintenance.auto=false` and `gc.auto=0` in the bare origin's own config in `mk_wt_repo`/`mk_started_repo` would remove them.
- `wt()`: `run env -C "$d" ...` costs an `env` exec per launch (24 in blocked_by_format alone); a `(cd "$d" && exec bash ...)`-style runner would drop one exec per launch.
- `mk_git_shim`: every git call of a shimmed run goes through `/bin/sh` first (about 100 extra execs in rare_messages).

## Confusions

<!-- only include when something was genuinely unclear during execution -->
- Close-out 2026-12-26, decided by the orchestrator: status `done`. Git Bash `validate.sh quick` on a039c5c (orchestrator, 2026-12-26, all three Phase 20 stories landed): exit 0, 226 s wall (269 s after Phase 19, 394 s before it), 175 passed / 4 n/a, System handles +17,876.
