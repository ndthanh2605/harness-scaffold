# US-043 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-043-gate-messages-have-cases.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-043-gate-messages-have-cases@8ad2f6d`

## Plan

- [x] 1. Recount on the current code with a trace of the full suite
- [x] 2. Cases, script by script; each seen failing when its message is removed
- [x] 3. Fix the messages that cannot be printed as written
- [x] 4. Trace mode in `tests/run.sh`, with the accepted list; proven on a copy
- [x] 5. Full gate, WSL Debian, docs, matrix row

## Acceptance Criteria

- [x] AC1 recount in the Notes
- [x] AC2 a case or an accepted entry for each message
- [x] AC3 the trace check fails on an unlisted message and on a stale entry
- [x] AC4 the two broken messages fixed
- [x] AC5 time measured

## Validation

- [x] `bash scripts/validate.sh quick` on Git Bash with shellcheck: 111 of 111 cases, trace
  check clean, 5m50s
- [x] the full suite on WSL Debian (bash 5.2): 109 passed, 2 not applicable, trace check
  clean, 6s; exit 1 with a stale `WINDOWS_ONLY_MESSAGES` entry
- [x] one mutation per newly covered message (its print call removed, control flow kept):
  43 caught; the 6 that survive are the 6 accepted entries
- [x] the trace check on a copy: an unlisted message, a stale entry and a listed message
  that a case prints each give one `FAIL: message trace:` line, exit 1

## Deviations

None.

## Notes

- 2026-12-18: HEAD: 8ad2f6d. The human chose the full scope in chat (cases, accepted list,
  trace mode, gate fixes where a message is broken). Status `todo` -> `in_progress`.
- 2026-12-18: **Recount** (suite of 104 cases at 8ad2f6d; a message line is a call of the
  script's print function). Never printed: `validate.sh` 0 of 6, `harness-check.sh` 5 of
  26 (missing decision record, manifest entry without a file, the two matrix shape rules,
  the `CLAUDE.md` budget), `new-story.sh` 8 of 8, `story-worktree.sh` 10 of 46,
  `install-harness.sh` 21 of 24, `deviation-scan` 6 of 16. 50 of 126 in all. The old
  count (46 of 113, 2026-12-16) counted fewer lines; US-038 and US-039 had since covered
  all of `validate.sh`.
- 2026-12-18: **Broken messages.** `install-harness.sh` could never print "Target directory
  could not be created": under `set -e` a failed `mkdir -p` ended the script first, with
  only mkdir's own error. Now `mkdir -p ... || fail ...`. "Source file missing" for
  `CLAUDE.md` in local mode could not happen: local mode is chosen only when that file
  exists; the check is removed (awk on a missing file would still stop the script).
- 2026-12-18: **Accepted list** (6): `story-worktree.sh` "cannot read" (a file without
  read access), `install-harness.sh` "not writable" twice (a folder without write access;
  neither can be made on Windows), "installation stopped by user" and "unknown choice"
  (need a terminal), "curl is required" (a PATH without curl that still has git and bash).
- 2026-12-18: **Remote installs** had no case at all. `install_remote_source` runs the
  installer alone in a folder, so it fetches with curl, from a `file://` URL of the
  fixture: no network needed.
- 2026-12-18: **Time.** Full suite at 8ad2f6d: 4m42s without the trace, 4m30s with it
  (Git Bash, 8 jobs); 111 cases with the trace check: 4m42s. The difference is within the
  run-to-run spread, so the check runs on every full run, with no switch.
- 2026-12-23: **Linux.** Three `story-worktree.sh` messages are printed only on Windows:
  two by the junction cases (n/a elsewhere), and "is a link, but git tracks files there"
  (on Linux the other letter case is a new, untracked name, refused by another message).
  They are in `WINDOWS_ONLY_MESSAGES`: required on Windows, not elsewhere; an entry that
  names no message still fails.
- 2026-12-23: **Mutations.** A first pass that turned `fail` into `:` hung: in the
  installer's argument loop it skips the `shift`. Its leftover processes were stopped.
  The final pass turns `fail` into `exit 1; :`. One mutation hit the wrong line (two
  "git status failed" messages in `story-worktree.sh`); line 387 was then mutated by
  number and caught.
- 2026-12-23: **WSL from Git Bash.** `wsl -- bash -c '...'` passes the line through the
  login shell, which expands `$?` first; run a script file instead. Without `setsid` the
  installer finds `/dev/tty` and waits for an answer, so the suite hangs.
- 2026-12-23: Not done: an independent `harness-supervise` review.
- 2026-12-23: Status `in_progress` -> `human_review`.
- 2026-12-23: Renumbered from US-042: another session had pushed `US-042-scout-enrich-hook`
  (0a8c09d) while this story was in review. `harness-check.sh` passed with both packets.
- 2026-12-23: The human approved the merge and push in chat. Status `human_review` -> `merging`.
- 2026-12-23: Pushed 0a8c09d..bc25a83; Linux CI run 51248456999 green. Status `merging` ->
  `done`. New backlog item: "Two Story Packets Can Carry the Same ID".
