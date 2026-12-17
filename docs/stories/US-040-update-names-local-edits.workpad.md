# US-040 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-040-update-names-local-edits.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-040-update-names-local-edits@aafb841`

## Plan

- [x] 1. Cases first, seen red
- [x] 2. `scripts/install-harness.sh`
- [x] 3. Replay on the consumers
- [x] 4. Mutations, full gate
- [x] 5. Docs, matrix row

## Acceptance Criteria

- [x] AC1 edited files and block named
- [x] AC2 older versions not named
- [x] AC3 no history: says so
- [x] AC4 retired files
- [x] AC5 backups ignored
- [x] AC6 no terminal
- [x] AC7 consumers

## Validation

- [x] `bash scripts/validate.sh quick` on Git Bash with shellcheck: 100 of 100 cases, no skip
- [x] six new cases and `install_update_keeps_seeds` on WSL Debian with mawk
- [x] replay on copies of the three consumers
- [x] 21 mutations: 19 caught; one changes nothing, one hit needless code, now removed

## Deviations

None.

## Notes

- 2026-12-17: HEAD: aafb841. The human approved this item in chat ("duyet"). The packet
  is committed on the story branch, as for US-039.
- 2026-12-17: **History, not recorded hashes.** The backlog asked for hashes written at
  install time. The consumers have none, so the next update would still be blind. `git log`
  of this repository lists every version of every file (1020) in about 2 s.
- 2026-12-17: **Replay**, dry run on the state before the last update. DienChan: the four
  files its commit message names, plus `scripts/harness-check.sh` and the `CLAUDE.md`
  block. Compared with the nearest shipped version, both are real edits of one line, and
  both are obsolete (packets in epics; a note on the retired `harness-git-land`).
  JustMessenger: its two READMEs. LeanGoes-Dict: none. All three still hold
  `harness-git-land`. On today's state of all three: no edited file, that one retired
  file. The real DienChan run named the same six files as the dry run, in 22 s.
- 2026-12-17: **A defect of this change, fixed before commit.** The shared
  `backup_file` runs inside `$( )`, where bash turns `set -e` off, so a failed copy went
  on to replace the file. Each step now returns on failure, and
  `install_update_backup_fails` was red before that.
- 2026-12-17: **Mutations.** Four of the first run survived through gaps in the cases,
  which were strengthened. The CR mutation is caught on Linux only: awk on Git Bash drops
  CR by itself.
- 2026-12-17: **Changed on the way.** Without a terminal and without `--yes`, a real run
  now always stops with a message; before, it failed on `/dev/tty` or, where that file is
  missing, went on.
- 2026-12-17: **Not covered.** `--force` and `--override` do not name edits. Edits inside
  the `.gitattributes` block are not named. A remote install only says it cannot tell.
  The real update of the consumers was not run. No independent review.
- 2026-12-17: in_progress → human_review.
- 2026-12-17: The human approved in chat ("duyet Us 040"). human_review → merging.
- 2026-12-17: Pushed `aafb841..7439256`, Linux CI run 50070470850 green. merging → done.

## Confusions

None.
