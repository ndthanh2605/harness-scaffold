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

## Supervise (2026-12-26)

Independent supervise pass (fresh agent, no shared context with the
implementer) on b58f315, range ca42f1b..b58f315, worktree
`F:/Projects/harness-scaffold.worktrees/us-103-sup`.

### Verified (L0–L2)

- Declared Files: `git diff --name-only ca42f1b b58f315` lists 16 files, all
  16 declared; none undeclared.
- Deviations: `None.`; no open entry.
- Code untouched: `git diff -U0 ca42f1b b58f315 -- scripts/*.sh .harness`
  has no added or removed line that is not a comment (empty after filtering
  `^[-+][[:space:]]*#`). The shipped-file diff adds no US number or ledger id.
- Ships: `tests/script-conventions.sh` and `.harness/quick` are not in the
  installer manifest (`scripts/install-harness.sh` lists `.harness/*.example`
  only, no `tests/`); the check runs only in this repository's quick rung, so
  a consumer tree never sees its false positives.
- Rerun: `bash tests/script-conventions.sh` exit 0 (`... in 18 files, ... in
  the 10 that claim bash 3.2`); `TESTS_ONLY=script_conventions`,
  `script_conventions_more`, `script_conventions_comments` `bash tests/run.sh`
  each `all 1 case(s) passed`; `bash scripts/harness-check.sh` passed (101
  packets, no violations); shellcheck 0.12.0 on `scripts/*.sh
  .harness/*.example .harness/quick tests/run.sh tests/script-conventions.sh`
  clean.
- Red-before: the new check on `git archive bf52742 scripts .harness` reports
  exactly the 10 findings the Evidence names, exit 1 (the same 10 on ca42f1b).
- Pruning: each removed clause read against its site; the site facts kept
  (can_prompt's /dev/tty, read_text's NUL fallback, HISTORY unsorted because a
  blob is looked up, status_on_main's globals, scout-hook's JSON white space).
  Nothing a maintainer needs at the site was lost; the "git written out, not in
  a function" rationale is now the README's "function call" clause.
- AC1 met (README bullet next to the process rule, "stated here only"). AC3
  met for the wordings listed (case lines 2-8 flagged, 9-12 not).

### Needs your decision

- Missing or partial: AC2 "each per-site comment ... whose only content is the
  process rule or the idiom is deleted". `scripts/story-worktree.sh:453` "Two
  processes, not three: a pipe in $( ) costs a fork of its own" and
  `scripts/harness-check.sh:404` "(no subprocess)" remain; the workpad ticks
  AC2 and keeps the follow-up ("prune them once US-100 lands") only in Notes,
  with no backlog item or story. The new check does not match "costs a fork of
  its own", so nothing will flag it later. Disclosed; the 453 site is blocked by
  the 5-line collision invariant. Ledger: class of `replay-followups-not-filed`
  (row not edited: this pass appends rows only).
- Wrong: `tests/script-conventions.sh` `COSTRULE_RE` starts `#.*`, so it
  matches a `#` anywhere, not a comment: a probe
  `echo "${#files[@]} files; each costs one more process on Windows"` and a
  here-document line `# Why the scan is slow on Git Bash` are each reported as
  "a comment restates the process rules" (exit 1). AC3 says the check fails
  "on a comment". Low: repo-local, no such line in the tree today.
  Ledger: `comment-rule-matches-non-comment`.
- Command-line tool or script: missing a Linux run of the new check and case
  (disclosed: the orchestrator's final quick and Linux CI).
- Not asked for: none. (Nit, not a finding: `scripts/scout-hook.sh:30` and
  `scripts/story-worktree.sh:107` were trimmed without reflowing, 121 and 113
  columns.)
- Cold start: not required; the README change is a comment convention that the
  quick-rung check enforces, not a driver, setup script or feature map.
- L3: none (adds a check; weakens no validation).

### Re-check (2026-12-26)

Re-check of 345468d (the fixes) by the same independent supervisor. Clean.

- Comment lines only: `git diff -U0 345468d~1 345468d -- scripts .harness`
  has no added or removed line that is not a comment.
- AC2 now met: `scripts/story-worktree.sh` "a pipe in $( ) costs a fork of its
  own" and `scripts/harness-check.sh` "(no subprocess)" are gone; a grep for
  `subprocess|fork of its own|no process` in comments of `scripts/*.sh
  .harness/*.example` finds nothing. US-100 (d4d17cf) landed first, so the
  5-line collision invariant no longer binds line 455.
- Re-wraps: `scripts/scout-hook.sh:30-31` and `scripts/story-worktree.sh:108-109`
  under 80 columns, text unchanged.
- Anchoring: `COSTRULE_RE` needs `#` at line start or after a blank. Probe:
  `echo "${#files[@]} ... costs one more process ..."` no longer flagged;
  whole-line, tab-indented and trailing (`y=2 # ...`) comments still flagged.
  Residual, disclosed in the check header and the fixes note, low: a ` #`
  inside a quoted string and a here-doc line are still read as comments (false
  positive); `x=1;# ...` with no blank is missed (false negative). No such line
  in the tree.
- Case proves each fix: with the 75b2132 check restored,
  `TESTS_ONLY=script_conventions_comments bash tests/run.sh` fails (line 13
  flagged, line 14 not); with the 345468d check it passes.
- Rerun: `bash tests/script-conventions.sh` exit 0 (18 files);
  `script_conventions`, `script_conventions_more`, `script_conventions_comments`
  one at a time, each `all 1 case(s) passed`; shellcheck 0.12.0 on
  `scripts/*.sh .harness/*.example .harness/quick tests/run.sh
  tests/script-conventions.sh` clean; `bash scripts/harness-check.sh` passed
  (102 packets).
- Ledger: no new defect, no new row.

## Supervise fixes (2026-12-26)

Fixes for the findings of the supervise record above (comment lines only in
`scripts/`; US-100 has landed, so the collision rule no longer holds).

- MEDIUM (AC2, two restating comments left): `scripts/story-worktree.sh` drops
  "Two processes, not three: a pipe in $( ) costs a fork of its own" (the
  packet-is-text sentence stays); `scripts/harness-check.sh` drops "with bash
  builtins (no subprocess)" from the closure-claims note. `COSTRULE_RE` also
  takes "costs a fork/process of its own". Red-before: the new check run on the
  tree of the previous commit (`git archive HEAD scripts .harness`) reports
  `scripts/story-worktree.sh:455`, exit 1; the check of the previous commit
  does not flag fixture line 14 (`# A pipe in $( ) costs a fork of its own.`),
  the new one does.
- LOW (false positive on `${#`): `COSTRULE_RE` now needs the `#` at the start
  of a line or after a blank. Red-before: the check of the previous commit
  flags fixture line 13 (`echo "${#files[@]} files; each costs one more process
  on Windows"`), the new one does not. A line of a here-doc is still read as
  code (stated in the check's header); a `#` after a blank inside a quoted
  string would still count.
- Nits: `scripts/scout-hook.sh:30` and `scripts/story-worktree.sh:107` re-wrapped
  under 80 columns.
- Rerun: `bash tests/script-conventions.sh` (ok, exit 0); `TESTS_ONLY=` each of
  `script_conventions`, `script_conventions_more`, `script_conventions_comments`
  (ok); shellcheck 0.12.0 on list-packets.sh, harness-check.sh, scout-hook.sh,
  story-worktree.sh, tests/script-conventions.sh, tests/run.sh (clean);
  `bash scripts/harness-check.sh` (passed). Full quick not run.
