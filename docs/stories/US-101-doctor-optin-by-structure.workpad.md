# US-101 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-101-doctor-optin-by-structure.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/us-101@bf52742`

## Plan

- [x] Read the doctor's skills check: targets are backticked paths in skills.
- [x] Add `doctor_optin_by_structure` to `tests/run.sh`; prove it red at bf52742.
- [x] Replace the hand-kept `case` with the `.harness/` shape rule; drop the
  dead scout exception.
- [x] Run the new and affected cases one at a time, and `harness-check.sh`.
- [x] Packet, TEST_MATRIX row, backlog status.

## Acceptance Criteria

- [x] AC1 `.harness/new-flag` named, not flagged
- [x] AC2 missing `.harness/README.md` still flagged
- [x] AC3 manifest ships no extensionless `.harness/` file (asserted in the case)
- [x] AC4 existing doctor cases and `cdpath_root_lookup` green

## Validation

- [x] `TESTS_ONLY=doctor_optin_by_structure bash tests/run.sh` — red at bf52742
  (`expected no 'new-flag' in output, got: problem: ... names '.harness/new-flag'`), green after
- [x] `TESTS_ONLY=<case> bash tests/run.sh` for `doctor_clean_install`,
  `doctor_lists_problems`, `cdpath_root_lookup`, `doctor_cannot_run`,
  `doctor_drift_cannot_run`, `doctor_drift_from_source`, `packet_listers_agree`,
  `script_conventions`, `script_conventions_more` — all pass;
  `doctor_in_terminal` not applicable here
- [x] `bash scripts/harness-check.sh` — ok, no violations

## Deviations

### D1 — `.harness/README.md` added to Declared Files  (status: ratified)
- Planned: the six files in the packet's Declared Files.
- Actual / proposed: `.harness/README.md` also changes, to document
  `.harness/auto-lane` and `.harness/deviation-scan` for the typo check.
- Crosses invariant: Declared Files.
- Why: the supervise trade-off fix the orchestrator decided needs the README to
  name every extensionless `.harness/` file a shipped skill names.
- Resolution: ratified by the orchestrator, 2026-12-26.

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-26: worktree `us-101-doctor-optin` from bf52742 (orchestrated run;
  no pull: the orchestrator fixes the base).
- 2026-12-26: decided by the agent: the rule is by shape (`.harness/<name>`
  with no extension), because the installed doctor cannot read the manifest
  (`install-harness.sh` is not installed downstream). The premise is asserted
  against the manifest in the test case.
- 2026-12-26: decided by the agent: the scout exception is dropped, not
  replaced: no skill names `scripts/scout-hook.sh` or `scripts/scout-enrich.py`
  in backticks, and `doctor_clean_install` (consumer install without
  `--with-scout`) catches one that does.

## Confusions

<!-- only include when something was genuinely unclear during execution -->

## Supervise (2026-12-26)

Independent L2 pass (fresh agent, worktree `us-101-supervise` at ca42f1b, range
bf52742..ca42f1b).

**Verified (L0–L2):**

- Declared Files: `git diff --name-only bf52742..ca42f1b` lists the six declared
  files and nothing else.
- Deviations: `## Deviations` reads "None.".
- Rerun, one `TESTS_ONLY` run each, all `all 1 case(s) passed.`:
  `doctor_optin_by_structure`, `doctor_clean_install`, `doctor_lists_problems`,
  `cdpath_root_lookup`, `doctor_cannot_run`, `doctor_drift_cannot_run`,
  `doctor_drift_from_source`, `packet_listers_agree`, `script_conventions`,
  `script_conventions_more`. `bash scripts/harness-check.sh` → `ok: harness-check
  passed — 100 story packet(s) validated, no violations.` `validate.sh quick`
  not run (left to the orchestrator).
- Red before: with the bf52742 `scripts/harness-doctor.sh` put back,
  `doctor_optin_by_structure` fails with exactly the message in `## Evidence`.
- AC1 met: the case names `.harness/new-flag` and expects no `new-flag` output.
- AC2 met: `.harness/README.md` removed and named → reported; `1 problem(s)
  found.` and rc 1 pin that it is the only problem.
- AC3 met: the case's awk reads the manifest heredoc (`src:dst` lines,
  destination kept) and finds no extensionless `.harness/` entry; the installer
  writes no other `.harness/` file (only manifest lines 1358–1364 name one), so
  the shape rule's premise holds today.
- AC4 met: the doctor cases above pass, and `doctor_clean_install` installs a
  consumer without `--with-scout` and expects no problem.
- Scout exception: no `.claude/skills/**` file names `scripts/scout-hook.sh` or
  `scripts/scout-enrich.py` in backticks (`grep -rn 'scout-hook\|scout-enrich'
  .claude/skills` hits only prose at harness-scout/SKILL.md:38), so the dropped
  case was dead, and `doctor_clean_install` would catch a future one.
- Consumer view: the new shipped comment in `scripts/harness-doctor.sh` cites
  no story or ledger id; output format and exit codes are unchanged.

**Needs your decision:**

- Missing or partial: none for AC1–AC4. Product Contract part "no subfolder"
  has no case: removing `.harness/*/*|` from scripts/harness-doctor.sh:188
  makes a missing `.harness/hooks/pre` silently skipped, and
  `doctor_optin_by_structure`, `doctor_clean_install` and
  `doctor_lists_problems` all stay green (mutation run here). The code is right
  today (a probe reports `.harness/hooks/pre`); only the guard is missing.
  Severity low. `gate-rule-no-case`
- Wrong: none.
- Not asked for: none.
- Trade-off to confirm (no defect; matches the Product Contract): the shape rule
  also hides typos. A skill naming `.harness/git-mdoe` or `.harness/quik`
  (probe on a scratch copy: no problem printed) passed silently; at bf52742 both
  were reported, and `doctor_clean_install` would have failed on such a typo in
  a shipped skill. No other check reads skill paths, so a misspelled
  extensionless `.harness/` name in a shipped or consumer skill now reaches
  installs unnoticed. This narrows what a shipped check reports, which borders
  on the L3 category "weakening a validation requirement"; the backlog item was
  accepted by a human on 2026-12-26, so confirm the typo cost is accepted too.
  A cheaper middle ground, if wanted: still skip by shape, but have
  `harness-check.sh` (harness repository only) require each extensionless
  `.harness/` name in a shipped skill to be listed in `.harness/README.md`.

### Re-check (2026-12-26)

Independent re-check of the supervise fixes in 24c9b6a (range dab3848..24c9b6a).

**Verified (L0–L2):**

- Declared Files: the range touches `.harness/README.md`, `tests/run.sh`,
  `docs/TEST_MATRIX.md` and this story's packet and workpad, all declared;
  `.harness/README.md` is added to the list by D1.
- D1 reads `(status: ratified)`, names the crossed invariant (Declared Files) and
  the ratifier (orchestrator, under the user's standing go-ahead for
  orchestration runs); `harness-check.sh` → `ok: ... 101 story packet(s)
  validated, no violations.`
- Rerun, one `TESTS_ONLY` run each, all `all 1 case(s) passed.`:
  `optin_settings_documented`, `doctor_optin_by_structure`,
  `doctor_clean_install`, `doctor_lists_problems`, `cdpath_root_lookup`,
  `harness_check_hook_exec_bit`, `install_survives_windows_commit`,
  `install_without_terminal`.
- AC5 met: with `.harness/*/*|` removed from the doctor, `doctor_optin_by_structure`
  fails (`expected output containing 'names '.harness/hooks/new-flag'...`).
- AC6 met: the case appends `.harness/git-mdoe` and expects it; red before the
  README fix (with the dab3848 `.harness/README.md`: `... README.md does not:
  .harness/deviation-scan`). A probe of the helper on a scratch copy reports
  `.harness/git-mod`, `.harness/auto` and `.harness/README` and passes
  `.harness/quick`, so prefix typos are caught and no shipped name is a false
  positive.
- `.harness/README.md` (shipped): the new auto-lane section and the
  deviation-scan copy step cite no story or ledger id; the copy step matches the
  header of `.harness/deviation-scan.example` (copy, `chmod +x`, set globs); the
  links `docs/HARNESS.md` → **Auto lane** and `docs/FEATURE_INTAKE.md` → Lanes,
  Auto exist.

**Needs your decision:**

- Missing or partial: the whole-name guard of the helper (tests/run.sh:4206,
  `if (rest !~ /^[A-Za-z0-9_.-]/) return 1`) has no case. Replaced by
  `return 1`, `optin_settings_documented` stays green; the helper would then
  miss a typo that is a prefix of a documented name (`.harness/git-mod`,
  `.harness/auto`). The code is right today (probe above); only the guard is
  untested. Severity low. `gate-rule-no-case`
- Wrong: none.
- Not asked for: none.
- Nit (no row): the workpad's "Supervise fixes" note says "D1 below", but D1
  sits above it under `## Deviations`.

## Supervise fixes (2026-12-26)

Decided by the orchestrator, from the independent supervise pass above: keep
the doctor's shape rule, and restore typo detection in the harness repository
only, in `tests/run.sh` (not shipped).

- Fix 1 (low, `gate-rule-no-case`): `doctor_optin_by_structure` also names
  `.harness/hooks/new-flag` and expects it reported (2 problems now). Red by
  mutation: with `.harness/*/*|` removed from the doctor's `case`, the case
  fails with `expected output containing 'names '.harness/hooks/new-flag',
  which does not exist'`; green with the rule restored.
- Fix 2 (medium, typo trade-off): new case `optin_settings_documented` with
  helper `undocumented_optin_names`: every extensionless `.harness/<name>` a
  shipped skill names in backticks must appear as a whole name in
  `.harness/README.md`; the case also appends `.harness/git-mdoe` to a skill and
  expects it reported. Red before the README fix: `a shipped skill names a
  .harness/ file that .harness/README.md does not: .harness/deviation-scan
  .harness/auto-lane`. Fixed by naming `.harness/deviation-scan` in the
  plan-deviation section and adding an "Optional: auto lane
  (`.harness/auto-lane`)" section to `.harness/README.md`.
- Declared Files gains `.harness/README.md` (D1 above in effect; ratified by
  the orchestrator's instruction, recorded here as the ratification).
- Green, each in its own `TESTS_ONLY` run: `optin_settings_documented`,
  `doctor_optin_by_structure`, `doctor_clean_install`, `doctor_lists_problems`,
  `cdpath_root_lookup`, `harness_check_hook_exec_bit`,
  `install_survives_windows_commit`, `install_without_terminal`;
  `bash scripts/harness-check.sh` ok.

### Re-check fix (2026-12-26, orchestrator)

- Re-check finding 1 (prefix typo untested) fixed: `optin_settings_documented`
  also adds `.harness/git-mod`, a prefix of the documented `.harness/git-mode`,
  and expects it reported. Red by mutation: with the whole-name guard in
  `named()` replaced by `return 1`, the case fails ("a typo .harness/git-mod
  ... was not reported"); restored, it passes. The "D1 below" nit is fixed.
