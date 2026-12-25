# US-083 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-083-cdpath-safe-root.md. -->

**Environment:** `windows:F:/Projects/harness-scaffold.worktrees/US-083@04aa608`

## Plan

- [x] 1. `CDPATH= cd -- "${0%/*}/.."` in every root lookup: the seven scripts
  and hook with the `case "$0"` form, `harness-check.sh` (two lines become
  one), and the installer's `SCRIPT_DIR` lookup.
- [x] 2. `tests/script-conventions.sh`: blanks after `$(` and backticks in the
  process rule; a new cdpath rule; `[[ -v`/`[ -v`/`test -v`, `read -N`/`-i`,
  `shopt -s lastpipe` in the bash 4 list; its own `cd "$root"` made safe.
- [x] 3. The bash 3.2 claim line in `commit-lint.sh`, `new-story.sh`,
  `scout-hook.sh`, `story-worktree.sh`, `validate.sh`.
- [x] 4. `scripts/README.md`: the root-lookup rule and the added bash 4 forms.
- [x] 5. Cases `script_conventions_more` and `cdpath_root_lookup`, appended to
  `ALL_CASES`.

## Acceptance Criteria

- [ ] AC1 CDPATH-safe root lookup (case `cdpath_root_lookup`) — written, not run
- [ ] AC2 fuller convention check (case `script_conventions_more`) — written, not run
- [ ] AC3 five scripts claim bash 3.2 and pass (case `script_conventions`) — not run
- [x] AC4 `scripts/README.md` updated

## Validation

- [ ] `TESTS_ONLY="script_conventions script_conventions_more cdpath_root_lookup" bash tests/run.sh`
- [ ] `bash scripts/validate.sh quick` — deferred to the orchestrator's one final pass (speed mode)

## Deviations

None.

## Notes

- 2026-12-25: speed mode: no tests, linters or validation run in this session;
  verification is deferred to one final orchestrator pass. A grep probe of the
  new regexes over `scripts/*.sh` and `.harness/*.example` found no non-comment
  hit other than the seven bare `cd "${0%/*}/.."` lines (now fixed), and the
  existing bash 4 patterns found nothing in the five newly claimed scripts.
- Decision: the cd rule flags only a `cd` whose argument starts with `$0` /
  `${0…}`; `harness-check.sh` was rewritten to that direct form so the rule
  covers it. The installer's indirect `cd "$PARENT"` (line ~1021) was fixed
  by hand; the rule does not see it.
- Decision: `scripts/README.md` updated (not in the orchestrator's file list,
  but the backlog item asks for it and README is the one statement the check
  points at). The quick-rung sentence now says "first three rules".
- Decision: the `-v` rule covers `[[ -v`, `[ -v` and `test -v` (all bash 4.2);
  `read -i` is added next to `read -N` (both bash 4), as the backlog suggests.
- Decision: messages keep the `$(dirname starts a process` text for the
  `$(` forms (the existing case greps it); a backtick form prints
  `` `dirname starts a process``.
- Open edge: other `cd` calls on a relative path are still CDPATH-prone but
  are not root lookups: `install-harness.sh` line ~137 (`cd "$PARENT"` while
  resolving the target path) and `harness-doctor.sh` `--source` (`cd
  "$source_dir"`). Out of this story's file scope; candidates for a backlog item.
- Open edge: the check scans `scripts/*.sh` and `.harness/*.example` only; no
  skill ships a shell script today (checked the installer manifest).

### Final-pass fixes (decided by the fix agent)

The final `validate.sh quick` after Phase 16 failed; fixed on `fix/phase16-quick`:

- The root-lookup form is now `CDPATH='' cd -- …`: shellcheck 0.12.0 reports
  `CDPATH= cd` as SC1007. Changed in every script, the example hook, the checker,
  `scripts/README.md`, this story, `docs/TEST_MATRIX.md`, `docs/ROADMAP.md` and
  `docs/HARNESS_BACKLOG.md`. Workpads keep the old text as a record.
- The checker masks only `CDPATH='' cd`, so the older `CDPATH= cd` now counts as
  a bare cd; `script_conventions_more` proves it (fx4b.sh line 4, 11 findings).
- The process message printed `BASH_REMATCH[3]` (the character after the
  command) instead of `[2]` (the command), so `$(dirname` became `$("`. The
  convention cases stopped at that first failed expectation, so the usage,
  cannot-enter and no-scripts messages were never printed: the message trace
  findings came from that, not from a missing case. No UNTESTED_MESSAGES entry.
- `harness-check.sh`: `ROOT` was set but never read (SC2034); the assignment
  is gone, `|| exit 2` stays.
- The `ok:` line passes `$0` as a `%s` argument (SC2016).
- `tests/run.sh`: the `done` status argument of `mk_packet` is quoted (SC1010).
- Close-out 2026-12-25, decided by the orchestrator: status `done`. Verified in one final `validate.sh quick` pass after all Phase 16 stories landed.
