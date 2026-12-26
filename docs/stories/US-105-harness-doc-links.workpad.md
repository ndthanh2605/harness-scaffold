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
