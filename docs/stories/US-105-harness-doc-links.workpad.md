# US-105 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-105-harness-doc-links.md. -->

**Environment:** `win10:F:/Projects/harness-scaffold.worktrees/us-105@2a1e8b5`

## Plan

- [x] 1 Move the full `harness-check.sh` check list into `scripts/README.md` (from the script).
- [x] 2 Shorten the L0/L1 bullets and the Validation Ladder of `docs/HARNESS.md`, with links.
- [x] 3 Move the hook-author exit-code detail into `.harness/README.md` → Writing a hook: exit codes.
- [x] 4 Point the Plan Deviation Protocol at `RECORD_FILES` instead of copying the list.
- [x] 5 Append the `docs/TEST_MATRIX.md` row.

## Acceptance Criteria

- [x] AC1 L0/L1 bullets short, linked; full check list in `scripts/README.md`.
- [x] AC2 exit-code contract kept; detail in `.harness/README.md`.
- [x] AC3 `RECORD_FILES` pointer.
- [x] AC4 link targets kept; State Machine, Stop Conditions, workpad, Task Loop untouched.

## Validation

- [ ] `bash scripts/validate.sh quick` — deferred to the orchestrator's final pass (speed mode)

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

- 2026-12-26: worktree `F:/Projects/harness-scaffold.worktrees/us-105`, branch
  `us-105-harness-doc-links` from 2a1e8b5. Lane normal. Reduced scope (human,
  2026-12-26): docs half only; the rung examples already exit 2 on "not
  configured", so `.harness/*.example` is not touched.
- Decided by the orchestrator's delegate: the exit-code contract sentence stays
  in `HARNESS.md` (the `.harness/*.example` headers and `deviation-scan.example`
  link to "docs/HARNESS.md, Exit codes" and cannot be edited here), and only the
  hook-author detail (what is exit 2, `make` mapping, `make -n`) moves.
- Decided by the orchestrator's delegate: `scripts/README.md` is rebuilt from
  `scripts/harness-check.sh` (the truth), adding what both copies lacked: one
  packet per story ID, `## Status`/`## Acceptance Criteria`, `Pending` Evidence
  on `human_review`/`merging`, untracked-by-manifest scripts, the ADOPTION seeds
  block, the matrix shape, the rule budget warnings.
- Decided by the orchestrator's delegate: the auto-lane check 2 in the State
  Machine keeps its one-line summary of deviation-scan (it is a gate condition,
  not a restatement of the rules).
- Decided by the orchestrator's delegate: no new test case. A test that HARNESS.md
  lacks a given phrase would pin prose; nothing cheap guards the intent.
- Tests that read `docs/HARNESS.md` text: `harness-check.sh` (decision record
  references, State Machine hint), `tests/run.sh` case
  `status_hints_follow_state_machine` (State Machine table, unchanged), the
  install/update cases (whole file, no prose). None pinned the removed prose.
- Speed mode: nothing was run; verification deferred to the final pass.

## Supervise (backfill, 2026-12-26)

Independent `harness-supervise` pass on `a6c34b9` (closing docs `c82d664`), in
worktree `us-105-sup` on `main` at `c82d664`. Judged from a consumer
repository's side.

### Verified (L0–L2)

- Declared Files: `git show --name-only a6c34b9` touches the six declared files
  only; `c82d664` touches the US-105 packet (declared) and record files.
- Deviations: `None.`; no open entry.
- Rerun: `bash scripts/harness-check.sh` → 106 packets, no violations;
  `bash scripts/validate.sh quick` → 200 passed, 5 n/a (Windows-only), shellcheck
  clean, `passed with 5 skipped check(s)`; `TESTS_ONLY="status_hints_follow_state_machine
  install_survives_windows_commit doctor_optin_by_structure optin_settings_documented
  templates_no_boilerplate"` → 5 passed.
- Links: `scripts/README.md` and `.harness/README.md` are in the install manifest
  (`scripts/install-harness.sh:1353,1363`); the anchor
  `#writing-a-hook-exit-codes` matches the heading `## Writing a hook: exit codes`;
  the `.harness/*.example` headers' "docs/HARNESS.md, Exit codes" still resolve
  (the contract and the missing-tool sentence stayed). `RECORD_FILES`
  (`.harness/deviation-scan.example:54-58`) equals the removed list.
- `scripts/README.md` → `harness-check.sh` matches every `viol`/`warn` in
  `scripts/harness-check.sh` (status, AC, workpad, fence, duplicate ID, open
  deviation, Pending Evidence in done/human_review/merging, claims, decision
  records, manifest both ways, untracked-by-manifest scripts, seeds, citations,
  matrix shape, skill frontmatter, exec bit, budgets, evidence outside `docs/`),
  except the scope noted below.
- `.harness/README.md` → Writing a hook: exit codes matches `scripts/validate.sh`
  (`not_run_rc` 2/126/127 → exit 2, other non-zero a finding; absent hook 127,
  not executable 126).
- Moved text kept: doctor detail (`scripts/README.md:132-142`), skip-line rules
  (`.harness/README.md:40-46`), L1 detail (`.harness/README.md:146-166`).
- AC2, AC3, AC4 met; AC1 met except finding 1. State Machine, Stop Conditions,
  workpad and Task Loop sections untouched by `a6c34b9`.

### Needs your decision

- Wrong (AC1, `[INVARIANT]` "no change to any rule's meaning"):
  `docs/HARNESS.md:335-343` (L1 bullet) drops "new source files missing from the
  active story's Declared Files" and says the gate "reads only commits whose
  subject names the story", which now reads as covering the whole gate. The scan
  reads the whole `BASE..HEAD` diff, staged and working-tree files
  (`.harness/deviation-scan.example:219-221`). Scenario: a cold-start agent asked
  whether an uncommitted new source file is checked answered "probably not
  seen". Fix: name the new-source-file check again and scope the "only commits
  whose subject names the story" sentence to the Declared Files commit check.
  Ledger `rule-condition-paraphrase`.
- Wrong (Design Notes "the script is the truth"): `scripts/README.md:71-77`
  lists the decision-record and `US-<n>` citation rules as their own bullet, but
  `scripts/harness-check.sh:478-690` runs them only where
  `scripts/install-harness.sh` exists, which a consumer repository never has
  (the old HARNESS.md said "Where the installer exists"). Scenario: a consumer
  maintainer relies on harness-check to catch a decision-record citation in
  their managed `CLAUDE.md` block; it never runs. Fix: nest the citation bullet
  under the "where `scripts/install-harness.sh` exists" bullet, or prefix it the
  same way. Ledger `rule-condition-paraphrase`.
- Docs or skills for agents: missing cold start (not disclosed). Supervise ran
  one (fresh agent, throwaway checkout, start at `docs/HARNESS.md`): it wrote a
  correct `make`/`ruff` hook from the linked `.harness/README.md` and found the
  `RECORD_FILES` list, but missed finding 1 and had to infer finding 2. Ledger
  `skill-cold-start-missing`.
- Missing or partial: none beyond the AC1 item above.
- Not asked for: none.
- L3: none (docs restructure; no validation requirement removed).

### Backfill fixes (2026-12-26, orchestrator)

- Finding 1: the L1 bullet in `docs/HARNESS.md` names the new-source-file
  check again (whole diff since the base, staged and working-tree files
  included) and limits "reads only commits whose subject names the story" to
  the Declared Files commit check.
- Finding 2: in `scripts/README.md` the decision-record and story-ID citation
  rules carry the "where `scripts/install-harness.sh` exists" condition again.
- Finding 3 (no cold start recorded): the supervisor's own cold start, above,
  stands as that proof; not repeated.

## Supervise re-check (2026-12-26)

Independent `harness-supervise` re-check of the fix `d70badd`, in worktree
`us-105-re` on `main` at `cbdb0fb`. The scripts are the truth.

### Verified (L0–L2)

- Declared Files: `d70badd` touches `docs/HARNESS.md`, `scripts/README.md` and
  this workpad, all declared.
- L1 bullet, check 1 (`docs/HARNESS.md:337`): "a workaround marker added
  without a `DEVIATION:` note" matches `.harness/deviation-scan.example:242-270`.
- L1 bullet, check 2 (`docs/HARNESS.md:337-339`): new source files against the
  active story's Declared Files, read from committed, staged and untracked
  additions since the base, matches `.harness/deviation-scan.example:218-238,272-294`.
- L1 bullet, check 3 (`docs/HARNESS.md:340-343`): a story commit's file outside
  that story's Declared Files, minus the exemptions of
  `docs/HARNESS.md:295-300` (packet, workpad, bundle, `<ID>-artifacts/`,
  `RECORD_FILES`) and `### D<n>` entries, matches `check()` at
  `.harness/deviation-scan.example:441-456`. "That last check" now scopes the
  commits-only sentence to check 3, as finding 1 asked.
- Skips and exit 2 (no `in_progress` story, several, no packet, no base, the
  commit check unable to run) are not restated in the bullet; it links
  `.harness/README.md` → Optional: plan-deviation marker gate, which states the
  active-story and base rules (`.harness/README.md:175-193`).
- `scripts/README.md:71-79`: the decision-record and `US-<n>` citation rules
  now carry "where `scripts/install-harness.sh` exists", matching
  `scripts/harness-check.sh:478-690`, where both run inside that `if` (the
  story-ID scan at :643-660 too).
- Other removed sentences of `a6c34b9` keep their conditions in their new home:
  the skip-line rule ("the rung keeps its exit code", `n/a:` "cannot apply on
  this machine", `.harness/README.md:40-46`); the exit-code bullets
  (missing tool "alone never makes the exit code non-zero", the partial-run
  `2` "when the part that ran found nothing", the `make` mapping), moved verbatim
  to `.harness/README.md` → Writing a hook: exit codes; open deviation "in any
  wording ... but not in quoted text"; the symlinked rung hook; skill frontmatter
  "the project's own included"; the evidence warn (now "outside `docs/`", which
  `scripts/harness-check.sh:855` confirms); doctor exit codes
  (`scripts/README.md:141-143`).
- Rerun: `bash scripts/harness-check.sh` → `ok: harness-check passed — 106
  story packet(s) validated, no violations.`

### Needs your decision

- Wrong (AC1, "no change to any rule's meaning"): `docs/HARNESS.md:342` says
  the commit check "reads only commits whose subject names the story". The
  pre-US-105 bullet also said "commits already on the remote's default branch
  are left out"; `a6c34b9` dropped that and `d70badd` did not restore it.
  The script also leaves out merges (`.harness/deviation-scan.example:303-315`;
  stated in `.harness/README.md:160-164`). Scenario: in the push-to-main
  workflow, once the story's commits are pushed, the commit check reads none
  of them, but a reader of HARNESS.md takes every story-scoped commit to be
  checked. Fix: end the sentence "..., and not merges or commits already on
  the remote's default branch". Ledger `rule-condition-paraphrase`.
- Missing or partial: none beyond the item above.
- Not asked for: none.
- L3: none.
- Outside this story (pre-existing, `5c593a9`, not in the US-105 diff):
  `.harness/README.md:165-166` says the scan "exits 2" when the commits cannot
  be read, but `.harness/deviation-scan.example:501-504` exits 1 when another
  check found something. No ledger row from this re-check.

### Re-check fixes (2026-12-26, orchestrator)

- The L1 bullet's commit-check sentence again says merges and commits already
  on the remote's default branch are not read.
- Outside this story, fixed alongside: `.harness/README.md` now says a scan
  whose commit check cannot run exits 1, not 2, when another check found
  something (as the hook does).

### Third supervise (2026-12-26, orchestrator)

- Re-review of 775b520: both corrected sentences match `.harness/deviation-scan.example`
  (`--no-merges` and `^<remote>` in the commit check; exit 2 only when no
  other check found something). Every line the US-105 range removed from
  `docs/HARNESS.md` was traced to its new home; no rule condition lost; every
  link target exists. No defects.
