# US-084 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-084-backfill-small-edges.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/US-084@3ff89be`

## Plan

- [x] 1. Anchor the CRLF allowlist in `tests/run.sh` to `<ID>-artifacts/`; extend `no_committed_crlf`.
- [x] 2. `cite_grep` in `scripts/harness-check.sh` keeps grep's exit code for both citation rules; report exits 2 when nothing else failed.
- [x] 3. New case `citation_unreadable_file`, registered after `story_id_citation`.
- [x] 4. Proceed sub-run at the end of `story_worktree_remove_mount_fallback`.
- [x] 5. make's own exit 2 in `docs/HARNESS.md` and the five `.harness/*.example` hooks.

## Acceptance Criteria

- [ ] AC1 `no_committed_crlf` (written, not run)
- [ ] AC2 `citation_unreadable_file` (written, not run)
- [ ] AC3 `story_worktree_remove_mount_fallback` (written, not run; Linux with unshare only)
- [x] AC4 docs edited; no repo story ID added to a shipped file

## Validation

- [ ] `bash tests/run.sh no_committed_crlf citation_unreadable_file story_worktree_remove_mount_fallback story_id_citation decision_citation` — deferred
- [ ] `scripts/validate.sh quick` — deferred to the final orchestrator pass (speed mode)

## Deviations

None.

## Notes

- 2026-12-25: speed mode. No test, lint or validation run here; verification is
  deferred to one final orchestrator pass.
- 2026-12-25: Decision — a grep read error does not stop harness-check at once:
  the rules finish on the files grep could read, the error is printed, and the
  report exits `2` only when no violation was found (else `1`), matching the
  rung rule "found problems and could not run → 1". The flag is read as
  `${cite_unrun:-0}` in the report so no line near the root lookup (US-083's
  edit) changes.
- 2026-12-25: Decision — all four citation greps (shipped files and the CLAUDE.md
  HARNESS block, for both rules) go through `cite_grep`, not only the two
  multi-file ones.
- 2026-12-25: Decision — the make caveat takes the backlog's first option: check
  the target first with `make -n check >/dev/null 2>&1 || exit 2`. The same line
  goes above the mapping line in the five example hooks, which repeat the
  mapping (Declared Files list them).
- 2026-12-25: Decision — the unreadable-file case uses `chmod 000` on
  `docs/GLOSSARY.md` (read by no other harness-check rule) and is
  not_applicable where the file stays readable (Windows, root); a PATH grep shim
  was rejected as it would fake the very exit code under test.
- 2026-12-25: The proceed sub-run is last in the mount case because it deletes
  the worktree; its table holds the worktree's parent and a `<worktree>-other`
  sibling, so a prefix match would refuse.
- 2026-12-25: This repository's index holds CRLF only in
  `docs/stories/US-055-artifacts/runs/`, which the anchored allowlist still exempts.
- Close-out 2026-12-25, decided by the orchestrator: status `done`. Verified in one final `validate.sh quick` pass after all Phase 16 stories landed.

## Backfill review (2026-12-25)

Independent post-landing review (harness-supervise checks) on main `4093cca`,
branch `review/phase16-a`. Red-before: detached worktree at `450f864^` with
main's `tests/run.sh` copied in (Windows, Git Bash), and a WSL Debian clone
(bash 5.2, user namespaces available) for the Linux-only cases.

- `TESTS_ONLY="no_committed_crlf story_id_citation decision_citation citation_unreadable_file story_worktree_remove_mount_fallback"`
  - at `450f864^`, Windows: 3 passed, 2 n/a. `no_committed_crlf` passes there
    because `crlf_in_index` (the fix) lives in `tests/run.sh` itself; with the
    old awk filter (`$2 !~ /-artifacts[/]/`) put back into the copied file it
    fails: "expected notes.txt and tools/build-artifacts/env.sh …, got:
    notes.txt". Red-before confirmed that way.
  - at `450f864^`, WSL: `citation_unreadable_file` FAIL ("expected exit 2, got
    0 … grep: docs/GLOSSARY.md: Permission denied … harness-check passed");
    `story_worktree_remove_mount_fallback` passes, as expected: the new sub-run
    adds coverage of behaviour that already worked. Mutation check instead:
    `"$real"/*` → `"$real"*` in `refuse_mounts` makes the new sub-run fail
    ("…/US-101-alpha-other/m is a mount point inside …/US-101-alpha"), so it
    guards the prefix-sibling case.
  - at `4093cca` (main): Windows 3 passed, 2 n/a; WSL all 5 passed (CI run
    51763225930 on ubuntu also green).
  - `decision_citation`, `story_id_citation`: green before and after
    (regression for the `cite_grep` refactor).
- Declared Files match the touched files of `450f864` exactly. Deviations:
  none.
- AC1–AC4 met. The five example hooks carry the identical `make -n` line. The
  new `docs/HARNESS.md` sentence adds an exit-2 case and does not weaken a
  validation rule: no L3 touch. No ledger row: the findings below are nits.

Findings:

- nit — `.harness/{quick,integration,e2e,platform,release}.example:12` and
  `docs/HARNESS.md:445`: `make -n check >/dev/null 2>&1 || exit 2` throws away
  make's stderr, so when the target is missing `validate.sh` reports "could not
  run" with no reason. GNU make also runs `+`-prefixed and `$(MAKE)` recipe
  lines and remakes included makefiles under `-n`, so in a recursive Makefile
  the pre-check is not side-effect free. Suggested fix: keep stderr
  (`make -n check >/dev/null || exit 2`) and add "(make -n still runs `+` and
  `$(MAKE)` lines)" to the HARNESS.md sentence.
- pre_existing — `scripts/harness-check.sh:481`: an unreadable `CLAUDE.md`
  makes the `awk` that finds the HARNESS block fail before `cite_grep` runs, so
  `cb` is empty, `[ "$cb" -gt 0 ]` prints "integer expression expected", and the
  CLAUDE.md citation scan is skipped without setting `cite_unrun`; harness-check
  can still exit 0. Suggested fix: route that read through the same
  unreadable-file signal (`[ -r CLAUDE.md ] || cite_unrun=1`).

Decisions:

- Nit (`make -n` hides stderr, not side-effect free): decided by the orchestrator: fixed in `fix/phase16-backfill` (`db0db91`).
- Pre-existing (unreadable `CLAUDE.md` skips the scan): decided by the orchestrator: fixed in `fix/phase16-backfill` (`db0db91`).
