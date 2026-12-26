# US-102 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-102-declared-files-crossing-check.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/us-102@d4d17cf` (branch `us-102-declared-files-check`)

HEAD: d4d17cf

## Plan

- [x] Packet and workpad (normal lane: an opt-in shipped hook, new failure only for undeclared crossings).
- [x] Case `deviation_scan_declared_files` in `tests/run.sh`, red at d4d17cf.
- [x] Check 3 in `.harness/deviation-scan.example` (one `git log`, one `awk`).
- [x] `docs/HARNESS.md` (Plan Deviation Protocol: exemption list, L1), `.harness/README.md`.
- [x] Backlog item Status `accepted (human, 2026-12-26)`; TEST_MATRIX row.

## Acceptance Criteria

- [x] AC1 undeclared crossing fails (commit, story, file named).
- [x] AC2 a `### D<n>` entry naming the file passes; a comment-only entry or a longer path (`scripts/c.sh.bak`) does not.
- [x] AC3 own packet/workpad, records files and a `dir/` folder line pass.
- [x] AC4 no-story-ID commits skipped and counted; a merge whose subject names the story is not read.
- [x] AC5 two-story commit (either declares: pass; neither: fail naming both); unknown story `note:`; CRLF packet/workpad.
- [x] AC6 every `deviation_scan_*` / `deviations_*` case still green.

## Validation

- [x] `TESTS_ONLY=deviation_scan_declared_files bash tests/run.sh` at d4d17cf (hook unchanged): FAIL, "expected exit 1, got 0" — red before.
- [x] `TESTS_ONLY="<all 25 deviation_scan_* and deviations_* cases> deviation_scan_declared_files story_id_shape_one" bash tests/run.sh`: 26 passed, 1 n/a.
- [x] shellcheck 0.12.0 on `.harness/deviation-scan.example` and `tests/run.sh`: clean.
- [x] `bash tests/script-conventions.sh`: ok.
- [x] `bash scripts/harness-check.sh`: passed, 103 packets, no violations.

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — two files added to Declared Files for the supervise fixes  (status: ratified)
- Planned: Declared Files without `docs/templates/story.md` and `.claude/skills/harness-git-commit/SKILL.md`.
- Actual / proposed: the fix commit changes `docs/templates/story.md` (create, modify, rename or delete) and `.claude/skills/harness-git-commit/SKILL.md` (story ID as the commit scope); both added to Declared Files.
- Crosses invariant: the declared file list.
- Why: supervise items 1 and 2.
- Resolution: ratified by the orchestrator, 2026-12-26 (it asked for both changes).

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-26: Decided by the agent: the check lives in `.harness/deviation-scan` (it already has the story's commit range and runs in `quick` before a push; `harness-check.sh` reads one tree per commit and has no range), so it is opt-in L1 and this repository, which does not enable the hook, is not gated by it.
- 2026-12-26: Decided by the agent: every path of a story commit is checked, not only `SOURCE_RE`; packets and workpads come from the current tree (a deviation recorded later counts); `--no-merges --no-renames`; story IDs compare case-insensitively; a folder line ending in `/` covers files below it, no globs (none are used in packets); a deviation entry counts in any status (open entries on a done story are harness-check's job); an unknown or ambiguous story is a `note:`, not a failure.
- 2026-12-26: Sanity: `STORY_DIR=docs/stories/US-013-harness-script-tests DEVIATION_BASE=bf52742 bash .harness/deviation-scan.example` over bf52742..d4d17cf: 5 story commits checked, clean. From a984fcc~1: 13 checked, clean, since US-096/US-097 D1 names `scripts/harness-doctor.sh`; with that name blanked out of both workpads it fails on a984fcc as the backlog item describes. Full history (508 commits, 4.6 s): 345 checked, 162 skipped, 1 finding: 81862fe (US-014) changed `.gitignore`, undeclared, no deviation. An independent Python recount of the whole history agrees (2 crossings, one named by a deviation).

## Confusions

<!-- only include when something was genuinely unclear during execution -->

## Supervise (2026-12-26)

Independent pass (fresh subagent, worktree `us-102-supervise` at 9ab4caf, range a9e04b6..9ab4caf). Report, not approval; status unchanged.

**Verified (L0–L2)**

- Declared Files: `git diff --name-only a9e04b6 9ab4caf` lists 8 files, all declared. Deviations: `None.`
- Rerun: `TESTS_ONLY="<all 26 deviation_scan_* / deviations_* cases> story_id_shape_one" bash tests/run.sh`: 26 passed, 1 n/a. shellcheck 0.12.0 on the hook and `tests/run.sh`: clean. `tests/script-conventions.sh`: ok. `scripts/harness-check.sh`: passed, 103 packets.
- Red before: the a9e04b6 hook (same as d4d17cf) fails the new case, "expected exit 1, got 0".
- E2E sanity: `bf52742..9ab4caf` clean (12 story commits, 1.4 s); whole history 352 checked, 162 skipped, one finding 81862fe/US-014 `.gitignore` (1.8 s); with `scripts/harness-doctor.sh` blanked from the US-096/US-097 bundle workpads, a984fcc fails naming both stories.
- Mutations killed by the case: comment stripping (`v = line`), the path-boundary test after a name, the folder-line check, the own-workpad exemption, ID lower-casing.
- By hand: paths with a space and `café` pass; a bundle's `execplan.md`/`design.md` fences, a `dir/` line in a bundle document and a new file in the bundle folder pass; a deviation in another story's workpad, or under `## Notes`, does not count.
- AC1–AC6 met by the diff; Product Contract matches the hook.

**Needs your decision**

- Coverage rests on the commit scope naming the story: `harness-git-commit` asks only for `type(scope):`, so on a story branch whose story the scan already knows, `feat(auth): ...` touching any undeclared file is skipped (AC4 asks for that; design call, no ledger row).
- A rename or delete in a story commit fails unless the old path is declared (`--no-renames`; reproduced); only the packet's Design Notes say so, not `.harness/README.md`, `docs/HARNESS.md` or the story template. Also: the `US-XXX-artifacts/` folder the story template's Evidence section recommends is not exempt (unlike a bundle folder), so it must be declared. `consumer-doc-omits-gate-rule`
- `docs/HARNESS.md:214-217` auto-lane check 2 still describes the scan as new source files plus markers only. `lane-rule-not-propagated`
- AC2's "under `## Deviations`" is unproven: `insec = 1` at `.harness/deviation-scan.example:389` survives the case. AC5's CRLF part is unprovable on Git Bash (MSYS awk drops `\r`; removing the packet `sub(/\r$/...)` survives here); Linux CI is the only proof. `ac-restriction-no-case`
- `fix(e07-us-007): ...` is counted as no story ID (upper-case-only epic in the token shape, line 411) while plain IDs fold case. `id-case-folding-partial`
- An awk failure at line 316 falls back to `ds_out=""` and prints `clean.` with 0 commits checked. `gate-fails-open-on-tool-error`
- Commits of other stories inside `BASE..HEAD` (push-to-main base = workpad `HEAD:` after a rebase pull) are checked too, so another story's crossing fails this story's scan, with a fix line pointing at that story's packet (reproduced). Check 2 already behaved this way for new source files; Check 3 widens it to every path. No ledger row (pre-existing behaviour).
- Packet has `## Invariants & Flex` twice (lines 101, 111), the second the template's placeholder. `template-section-left-in-packet`
- Consumers copy `.harness/deviation-scan.example` to `.harness/deviation-scan`; an `install-harness.sh --update` refreshes only the `.example`, so existing copies never gain Check 3 while `docs/HARNESS.md` L1 now describes it. Pre-existing shipping model, no row.
- Missing proof / Wrong / Not asked for: none beyond the items above.

### Re-check (2026-12-26)

Re-check of 496fd19 (fixes for the items above), same supervisor, worktree reset to 496fd19.

**Verified**

- `TESTS_ONLY="<all 26 deviation_scan_* / deviations_* cases> story_id_shape_one" bash tests/run.sh`: 26 passed, 1 n/a. shellcheck 0.12.0 on the hook and `tests/run.sh`: clean. `tests/script-conventions.sh` ok; `scripts/harness-check.sh` passed. The scan over a9e04b6..496fd19 here: 5 story commits, clean.
- Each new case line kills its mutation: `--find-renames` → `--no-renames`, the `<ID>-artifacts/` exemption removed, the epic upper-casing removed, the `^origin/...` exclusion removed, `insec = 1` (the Notes line), the counts-shape guard replaced by `true`.
- Declared Files of 496fd19: all 8 files declared; D1 (skill + template added) reads ratified (by the orchestrator, not a human).
- Remote rule by hand, with a bare remote: PR mode with `story/US-1-a` pushed to origin still checks the story's commits (origin/HEAD = origin/main is left out, not the story branch); no remote leaves nothing out (the case's own repos); `DEVIATION_MAIN` set to a local branch still leaves out origin/main, a stale origin/main only leaves out less.
- Renames: a rename + rewrite below git's similarity threshold reads as delete + add, so the old path must be declared, as the docs now say; a copy reads as an add of the new path.

**Needs your decision**

- Once the story's commits are on origin/<default> (a CI run on main, a rerun after an ff push, a fork whose story work sits on its own origin/main), Check 3 reads nothing and prints no Declared Files line at all; the scan ends `clean.` (reproduced: 5 story commits with 4 crossings, pushed to origin/main: clean). A summary line saying how many commits were left out would keep it from reading as a pass. `skipped-gate-reads-green`
- The fail-closed path exits 1 (a finding) where the exit contract gives 2 for could-not-run; a bad `DEVIATION_BASE=deadbeef` (header: a bad override is 2) now exits 1 (0 at 163affe). `exit-contract-not-applied`
- The `git log` failure branch (line 313) has no case: its `ds_ok=0` mutated to a no-op stays green (the case shims only awk); the awk's own `ds_ok=0` (line 465) is masked by the counts-shape guard. `fallback-path-no-case`
- With rename detection, moving an undeclared file into a declared folder (`git mv src/keep.ts src/feature/keep.ts`) passes: the file leaves its undeclared place unseen. Documented ("a rename counts as its new path"), so a trade-off for a human to accept. `rename-hides-deletion`
- Item 1 (subject-based attribution) kept by the orchestrator, now documented in `.harness/README.md`, `docs/HARNESS.md` and `harness-git-commit`; the lint does not enforce the story scope.
- Cosmetic: a lower-case scope is named as written with its first letter raised (`E07-us-907`, `Us-1`) in FAIL lines.

### Re-check 2 (2026-12-26)

Final re-check of bea8ee6..5c593a9, worktree reset to 5c593a9.

**Verified**

- `TESTS_ONLY="<all 26 deviation_scan_* / deviations_* cases> story_id_shape_one" bash tests/run.sh`: 26 passed, 1 n/a. shellcheck 0.12.0 on the hook and `tests/run.sh`: clean. `tests/script-conventions.sh` ok; `scripts/harness-check.sh` passed.
- Mutations killed: FAIL-line ID upper-casing, the left-out count (`ds_left=0`), the left-out clause of the summary, the `git log` failure branch (`|| :`), `exit 2` dropped, the `clean.` guard without `ds_ok`.
- Survivors, acceptable: the awk's `|| ds_out=""` → `|| :` is an equivalent mutant (the count-shape test decides); the `\r` strip in the in_progress lookup survives on Git Bash only because MSYS awk drops `\r` itself (Linux CI proves it); the upper-cased `note:` ID is untested (the case's ghost is already `US-999`).
- The whole-range-on-remote case prints `nothing checked — all 9 commit(s) ... left out`, then `clean.`, exit 0.

**Needs your decision**

- Exit 2 now wins over findings: with Check 1 and Check 2 failures and the Check 3 awk failing, the scan prints 2 violations and exits 2 (reproduced with the case's awk shim; same input with a working awk exits 1). `docs/HARNESS.md:514-515` gives 2 for a partial run only "when the part that ran found nothing", and `validate.sh` reports a hook's 2 as "could not run", hiding real findings. Exit 1 when `violations > 0` would match. `exit-contract-not-applied`
- The hook header (`.harness/deviation-scan.example:37-38`) still lists exit 2 as "no packet, no diff base, a bad override", not the unreadable commit range.
- `nothing checked` is a plain line, not `skip:`, so `validate.sh` still ends a plain `passed` (accepted by the orchestrator; visible only to a reader of the hook output).
- Rename into a declared folder: accepted as a documented trade-off (orchestrator).

## Supervise fixes (2026-12-26)

Fix commit on top of 163affe. Each item was decided by the orchestrator:

1. Subject-based attribution kept: giving commits with no ID to the active story would misfire on upstream commits. The limit is stated in `.harness/README.md` and `docs/HARNESS.md` (L1), and `harness-git-commit` step 5 now says that a story commit's scope is the story ID.
2. Renames: `--find-renames` replaces `--no-renames`, so only the new path counts; a plain delete still needs its path declared. The story's `<ID>-artifacts/` folder (normal packet or bundle: the folder next to it) is its own. The new wording is in `.harness/README.md`, `docs/HARNESS.md` and `docs/templates/story.md` ("create, modify, rename or delete").
3. `docs/HARNESS.md` auto-lane check 2 now names the commit check.
4. Case line: a `### D7` under `## Notes` naming `scripts/c.sh` does not count. The mutation `insec = 1` fails the case.
5. A lower-case epic prefix is accepted: the token's first letter is upper-cased before the shape match, so `fix(e07-us-907): ...` names E07's US-907.
6. Fail-open fixed: a failure of git log or awk, or a count line that does not parse, prints `FAIL — could not check the story commits of <base>..HEAD ...` and adds a violation (exit 1). Case line: an `awk` shim fails the check's awk.
7. Commits reachable from the remote's default branch are left out: `$MAIN` when it is `origin/*`, else the first of `origin/main` and `origin/master`. The summary says `(commits on <ref> left out)`. Case line: `origin/main` set at the crossing commit hides c.sh and d.sh, and m.sh (later) still fails.
8. The duplicate template `## Invariants & Flex` in the packet is removed.
9. `.harness/README.md` and the hook header say that `--update` refreshes only the `.example`: re-copy it to gain new checks.

Red before, each new case line checked by undoing its fix in a copy of the fixed hook (each run fails the case at the named step): `--no-renames` (scripts/free.sh flagged), artifacts exemption removed (run.txt flagged), `insec = 1` (c.sh passes under Notes), no upper-casing (f.sh not flagged), no `^origin/main` (c.sh flagged), fail check disabled (exit 0). The main-branch hook (163affe) fails the case too.


Verification after the fixes: one TESTS_ONLY run of all 26 `deviation_scan_*` / `deviations_*` cases plus `story_id_shape_one` gave 26 passed, 1 n/a. shellcheck 0.12.0 is clean on the hook and `tests/run.sh`. `tests/script-conventions.sh` passes. `scripts/harness-check.sh` passed (103 packets).

Sanity: bf52742..HEAD read 15 story commits (commits on origin/main left out) and was clean. The whole history, scanned in a clone without origin, read 355 story commits and skipped 162; its one finding was again 81862fe (US-014, `.gitignore`).

## WSL fix (2026-12-26)

- `bash scripts/wsl-gate.sh quick` on 496fd19 failed `deviation_scan_declared_files` at the CRLF step with `no in_progress story — skip`. The message-trace failure for the `FAIL — could not check the story commits` line followed from it: the case stopped before its awk-shim step.
- Cause, which predates this story: the hook's push-to-main in_progress lookup prints the first line after `## Status` with `NF > 0`. Linux awk (mawk/gawk) does not split on `\r`, so a CRLF blank line `\r` counts as that line and the status reads empty. Git Bash awk drops the `\r`. So the Check 3 code reads CRLF fine, but a CRLF packet of the active story is not found on Linux. This is a limit of the existing resolver; it was recorded here, not fixed (decided by the orchestrator: out of this story's scope; a candidate for the backlog).
- Change: the case now converts only the workpad and US-902's packet (a named story's Declared Files) to CRLF; the active packet stays LF.
- Verified: `bash scripts/wsl-gate.sh quick`: 192 passed, 12 n/a, validate:quick passed, message trace clean. Git Bash `TESTS_ONLY=deviation_scan_declared_files` passes.

## Supervise fixes, round 2 (2026-12-26)

Fixes for the re-check of 496fd19. Each item was decided by the orchestrator:

1. Left-out commits are counted. With a remote ref set, one `git rev-list --count --no-merges BASE..HEAD` gives the range size. The summary line ends `, <n> already on <ref> left out`. A range wholly on the remote prints `Declared Files: nothing checked — all <n> commit(s) of the range are already on <ref> and were left out.` instead of nothing.
2. Exit 2 when the commit check cannot run (the could-not-run code in the hook header); findings still exit 1. `DEVIATION_BASE=deadbeef` now exits 2.
3. Both failure sites are proven: a `git log` failure (`DEVIATION_BASE=deadbeef`, a new case line) and an awk failure (the shim). The awk's own `|| ds_ok=0` was dropped: a failed awk leaves no count line, and the count-shape guard is the one check for it.
4. A rename into a declared folder passes: an accepted trade-off. `.harness/README.md` and `docs/HARNESS.md` now say so, and that a heavily rewritten rename reads as delete plus add.
5. The CRLF bug that predates this story is fixed: the push-to-main in_progress lookup awk now strips `\r`. The CRLF step converts the active packet again. The lookup is in `.harness/deviation-scan.example`, which is declared, so no D2 entry is needed.
6. Story IDs in `FAIL` and `note:` lines are fully upper-cased (`E07-US-907`).

Red before, each case line checked by undoing its fix in a copy of the fixed hook:
- left-out count forced to 0: the origin/main line fails;
- exit 2 changed to 1: the shim line fails ("expected exit 2, got 1");
- the `git log` site's `ds_ok=0` made a no-op: the deadbeef line fails ("got 0");
- the count-shape guard made a no-op: the shim line fails ("got 0");
- no upper-casing: the E07-US-907 line fails;
- the `\r` strip removed in the lookup: in a WSL clone at 2494fa4 with the new case, the CRLF step fails with `no in_progress story — skip`; with the fix it passes.


Verification: one Git Bash TESTS_ONLY run of all 26 `deviation_scan_*` / `deviations_*` cases plus `story_id_shape_one` gave 26 passed, 1 n/a. shellcheck 0.12.0 is clean. `tests/script-conventions.sh` passes. `scripts/harness-check.sh` passed. `bash scripts/wsl-gate.sh quick` gave 192 passed, 12 n/a, and validate:quick passed.

## Re-check 2 fixes (2026-12-26, orchestrator)

- Finding 1 (exit 2 hid real findings): the hook now exits 2 only when the
  commit check could not run and nothing else was found; findings from
  Checks 1 and 2 still exit 1. New case lines at the end of
  `deviation_scan_declared_files` (a HACK marker in an undeclared new source
  file, with the commit check failing through the awk shim): red before the
  fix ("expected exit 1, got 2"), green after.
- Nit: the hook header's exit 2 line names an unreadable commit range.
- Rerun: all 26 `deviation_scan_*` / `deviations_*` cases (25 passed, 1 n/a);
  shellcheck clean on the hook.
