# US-103 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-103-process-cost-comments.md. -->

**Environment:** `win10:F:/Projects/harness-scaffold.worktrees/us-103@bf52742`

## Plan

- [x] 1 State the `$(exec ...)` idiom once in `scripts/README.md` → Shell Conventions.
- [x] 2 Prune or trim each restating comment in the shipped scripts, judged per site.
- [x] 3 Extend `tests/script-conventions.sh` with a comment rule; add case `script_conventions_comments`.
- [x] 4 Red-before on bf52742; shellcheck; the three cases; harness-check.

## Acceptance Criteria

- [x] AC1 README states the idiom (new bullet after the process rule) and that the rules live there only.
- [x] AC2 restating comments pruned (list in Notes).
- [x] AC3 check + case; red-before recorded.

## Validation

- [x] `bash tests/script-conventions.sh` — clean on the branch (exit 0)
- [x] `bash tests/script-conventions.sh F:/Projects/harness-scaffold` (bf52742 tree) with the new check — 10 findings, exit 1 (red-before)
- [x] old check on the case fixture — exit 0; new check — 7 findings (red-before of the case)
- [x] `TESTS_ONLY=script_conventions`, `script_conventions_more`, `script_conventions_comments` `bash tests/run.sh` — each ok
- [x] shellcheck 0.12.0 on touched scripts + tests/script-conventions.sh + tests/run.sh — clean
- [x] `bash scripts/harness-check.sh` — passed (100 packets)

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

- 2026-12-26: worktree `F:/Projects/harness-scaffold.worktrees/us-103`, branch
  `us-103-process-cost-comments` from bf52742. Lane normal (adds a check).
- Pruned (only the rule): harness-check.sh header "Builtins only: this runs on
  every gate" (pointer kept), the `$(exec git ...)` note above ev_prefix;
  harness-doctor.sh and deviations.sh header "one awk" lines; deviations.sh
  "exec saves the fork" before the final awk; validate.sh "Each process is slow
  on Git Bash" above passed(); list-packets.sh "one process fewer";
  install-harness.sh the `git -C ... written out, not wrapped in a function`
  block and "Each run is `$(exec ...)`"; story-worktree.sh "exec: a $( ) with a
  redirect otherwise costs a fork more"; deviation-scan.example the "bash
  builtins; grep does every match" and the `$(exec git ...)` notes.
- Trimmed (rule clause cut, site fact kept): harness-check.sh awk-pass block;
  install-harness.sh can_prompt, expand_path, split_path, make_parent,
  read_text, HISTORY; scout-hook.sh here-string (JSON white space kept);
  story-worktree.sh "git call made where first needed" and status_on_main
  ("call only in $( )" kept, reason restated as the globals); ls_lists;
  deviation-scan.example `find` emulation.
- Kept (decided by the agent, site-specific): list-packets.sh header "one sort
  or one git (a ref, already byte order)"; story-worktree.sh blocker_statuses
  "two processes in all" (the design of that function); harness-check.sh
  skill-frontmatter "builtins, not YAML" (no new dependency); scout-hook.sh
  "each alias costs about 0.2 s"; wsl-gate.sh header (repo-local, measured
  facts).
- Left because of the collision rule: story-worktree.sh:455 "a pipe in $( )
  costs a fork of its own" (within 5 lines of the Blocked By ID regex at 451)
  and harness-check.sh:405 "(no subprocess)" (7 lines from the STORY_ID_RE
  loop, left as it sits in US-100's edit area). The new check does not match
  either wording, so it stays green; prune them once US-100 lands.
- Decided by the agent: the check matches wording, not meaning — a whole-line
  or trailing comment with "slow/cost/dominates ... on (Windows) Git Bash",
  "$(exec ... one process", "costs a/one fork/process more", "costs one more
  process", "one/a process/fork fewer". It cannot catch a restatement in new
  words or one split across two lines (install-harness.sh's old "costs one
  more\n# process" would have slipped); a meaning check is not possible with a
  precise pattern. Folded into the existing grep, so no extra process.
- Decided by the agent: README also names the last-command `exec`, `REPLY`
  helpers and the here-string-not-pipe forms, because the pruned comments
  carried those too.
- Ledger `process-cost-rule-in-comments`: counts not edited (orchestrator).
  Its L1 column could add "and the comment wordings (US-103)".
- Out of scope, seen: scripts/wsl-gate.sh:10 cites "(US-068)"; it is repo-local
  (not in the installer manifest), so it may; tests/run.sh (repo-local)
  keeps many process-cost comments, untouched (append-only for this story).
