# US-039 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-039-quick-reports-both.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-039-quick-reports-both@438a17a`

## Plan

- [x] 1. Cases first, seen red
- [x] 2. `scripts/validate.sh`
- [x] 3. Docs
- [x] 4. Mutations, full gate
- [x] 5. Backlog counts, matrix row (the roadmap and the archive move wait for `done`)

## Acceptance Criteria

- [x] AC1 the hook runs after a violation
- [x] AC2 violations repeated, both results named
- [x] AC3 both failures named, also for a hook that is not executable
- [x] AC4 no `passed` line on a failed rung
- [x] AC5 everything else as before

## Validation

- [x] `bash scripts/validate.sh quick` on Git Bash with shellcheck: 94 of 94 cases, no skip
- [x] 14 mutations: every one is caught

## Deviations

None.

## Notes

- 2026-12-16: HEAD: 438a17a. The human said "continue" after this item was named as the
  next one. The packet is committed on the story branch, as for US-038.
- 2026-12-16: **Red first:** both new cases failed before the code.
- 2026-12-16: **Seen on this story itself.** Its workpad was still missing on the first
  full run: `quick` reported that and a shellcheck finding in one go. The old script
  would have stopped at the first.
- 2026-12-16: **The old `run_hook` ended the script** when a hook was not executable,
  which would have hidden the record error the other way round. It now returns, and the
  caller prints the same message.
- 2026-12-16: The note says the hook "exited 0", not "passed": it may have skipped checks.
- 2026-12-16: **Changed on the way.** The output of `harness-check.sh` now goes to stdout
  as a whole; its `FAIL:` lines are repeated on stderr. A failing quick hook now also
  shows its exit code, as the other rungs do.
- 2026-12-16: **Not covered.** Not run in DienChan itself, where the gap was found. No
  independent review was run. Linux is checked by CI after the push.
- 2026-12-16: in_progress → human_review.
- 2026-12-16: The human approved in chat ("duyet"). human_review → merging.
- 2026-12-16: Pushed `438a17a..6396dd7`, Linux CI run 49839063489 green. merging → done.

## Confusions

None.
