# US-038 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-038-stale-evidence-warning.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-038-stale-evidence-warning@5a34d72`

## Plan

- [x] 1. Replay the proposal over past pushes before writing code
- [x] 2. Cases first, seen red
- [x] 3. The check in `harness-check.sh`, the repeat in `validate.sh`
- [x] 4. US-037 clones and past states of four repos
- [x] 5. Mutations on Git Bash and WSL Debian (mawk)
- [x] 6. Docs, ledger, backlog, matrix row

## Acceptance Criteria

- [x] AC1 one line per story, committed or not
- [x] AC2 the silent cases
- [x] AC3 exit code unchanged, silent outside git
- [x] AC4 repeated last by `quick`
- [x] AC5 four of four clones; past states counted
- [x] AC6 `CLAUDE.md` untouched

## Validation

- [x] `bash scripts/validate.sh quick` on Git Bash with shellcheck: 92 of 92 cases, no skip
- [x] the four new cases on WSL Debian with mawk
- [x] 21 mutations: every one is caught

## Deviations

None.

## Notes

- 2026-12-16: HEAD: 5a34d72. The human asked for this story in chat. The packet is
  committed on the story branch, as for US-037, so the worktree was made with
  `git worktree add` and not with `story-worktree.sh start`, which needs a pushed packet.
- 2026-12-16: **Scope is narrower than the US-037 proposal.** That one named
  `human_review` and `done`. On 146 past pushes it would have warned on 111. The four
  misses of US-037 were all on a `human_review` story, so `done` is left out.
- 2026-12-16: **Red first:** three of the four cases failed before the code; the fourth
  asserts silence.
- 2026-12-16: **US-037 clones.** The four task A clones all get the warning for US-012.
  In one, the agent had renewed the workpad, and the line names only the row. The task B
  and C clones get none.
- 2026-12-16: **Past states** (each push point, 312 in all): scaffold 0 of 117,
  DienChan 6 of 144 (4 stories), LeanGoes-Dict 24 of 42 (one story), JustMessenger 0 of 9.
  The LeanGoes-Dict line is true today: US-005 waits in `human_review`, and
  `GeminiSettingsStore.cs` changed in `8d93b37` without its row.
- 2026-12-16: **Mutations.** Two of the first 20 survived at first. "Being presented" needed a code
  change after the rework commit; CRLF needed a trailing blank in the fixture, because
  two places strip the CR. Both cases were strengthened and then caught them.
- 2026-12-16: **Not covered.** No agent has worked with the warning yet, so it is not
  known whether they act on it. One renewal of the workpad counts, whatever it says.
  No independent review (`harness-supervise` by a fresh agent) was run.
- 2026-12-16: **Run time**, LeanGoes-Dict with 3 stories in `human_review`, Git Bash:
  about 1.3 s before and 2.9 s with the check (3.5 s before the git calls that do not
  depend on the story left the loop). Nothing is added when no story waits for review.
  That edit was covered by three more mutation runs, one of them new (21 in all).
- 2026-12-16: in_progress → human_review.
- 2026-12-16: The human approved in chat ("duyệt US-038"). human_review → merging.
- 2026-12-16: Pushed `5a34d72..abd41ab`, Linux CI run 49815049066 green. merging → done.

## Confusions

None.
