# US-033 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-033-portable-installs.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-033-portable-installs@0fb7713`

## Plan

- [x] 1. Failing cases in `tests/run.sh`: block in every mode, merge of an
  existing file, exec-bit check, `validate.sh` message, commit/clone round trip.
- [x] 2. `install-harness.sh`: collect the `*.sh` targets in the manifest loop,
  then write or replace the block in `.gitattributes` (AC1, AC2, AC3).
- [x] 3. `.gitattributes` of this repo, kept equal to the installer's block by
  a case.
- [x] 4. `harness-check.sh` exec-bit check (AC5), `validate.sh` message (AC6).
- [x] 5. Mutation per rule, on Git Bash and on WSL.
- [x] 6. AC3 comparison with DienChan's real file; AC4 rehearsal with WSL.
- [x] 7. Docs (AC7), with the documented commands run; TEST_MATRIX row.
- [x] 8. Full gate on Git Bash and on WSL.

## Acceptance Criteria

- [x] AC1 block in every mode that writes
- [x] AC2 merge of an existing `.gitattributes`
- [x] AC3 narrow block, DienChan's pins unchanged
- [x] AC4 end-to-end rehearsal with WSL
- [x] AC5 exec-bit check in `harness-check.sh`
- [x] AC6 `validate.sh` message
- [x] AC7 `docs/ADOPTION.md`

## Validation

- [x] `bash scripts/validate.sh quick` (shellcheck on `PATH`) — whole gate
- [x] mutation run — each new rule has a case that fails without it
- [x] `git check-attr` before/after on DienChan's `.gitattributes`
- [x] AC4 rehearsal script — Windows commit and clone, run by WSL Debian

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — `.harness/` files use `text=auto`, not `text`  (status: ratified)
- Planned: AC1 set `text eol=lf` for all `.harness/` files.
- Actual / proposed: `/.harness/** text=auto eol=lf`. The shipped scripts, listed
  by name, keep `text eol=lf`. AC1 in the packet is reworded to match.
- Crosses invariant: AC1 (unmarked, so `[INVARIANT]`).
- Why: supervise showed that the planned rule turns a project's own `binary`
  pin on `.harness/platform` into text, and git then changes the bytes of the
  file. That breaks the hook contract ("any language").
- Resolution: ratified by the main session on 2026-12-15, under the authority the
  user delegated that day; not ratified by the user directly.

### D2 — A file that already has several complete blocks keeps them  (status: ratified)
- Planned: AC1 says every install leaves one managed block.
- Actual / proposed: each complete block is refreshed in place and none is
  removed. A file with no block or one block still ends with exactly one.
- Crosses invariant: AC1 ("one managed block"), only for a file that already has
  two or more.
- Why: removing a block can pair two lone markers around it, and the next run then
  deletes project lines (F1). Keeping project lines is a marked `[INVARIANT]`.
- Resolution: ratified by the main session on 2026-12-16, under the authority the
  user delegated on 2026-12-15; not ratified by the user directly. AC1 reworded.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-15: Intake done and approved under the user's delegation of
  2026-12-15. Worktree and branch created from main (origin/main fetched,
  nothing to merge). todo → in_progress. HEAD: 0fb7713
- 2026-12-15: **Red first.** The six new cases failed on the scripts of
  `0fb7713`, each for the missing behavior (no `.gitattributes` written, no
  violation for a `100644` hook, no git fix in the message).
- 2026-12-15: **Design.** The block is generated in the manifest loop, so the
  script list has no second copy for consumers. This repo's own `.gitattributes`
  does have one; case `install_gitattributes_manifest` fails when it is stale and
  names the command that refreshes it. Outside the block this repo also pins
  `/scripts/*.sh` and `/tests/*.sh`, because the installer and the suite are not
  shipped. Text outside the block is copied with `head` and `tail`: awk on Git
  Bash drops every CR.
- 2026-12-15: **For the next rebase.** US-032 adds a script to the manifest. After
  the rebase run `bash scripts/install-harness.sh --directory . --merge --yes`
  and commit `.gitattributes`.
- 2026-12-15: **Limit of AC1** (superseded by D1). `text eol=lf` on all of `.harness/` also covers a
  hook that is a compiled program, and git may change its bytes. Built as the AC
  says; `docs/ADOPTION.md` and `.harness/README.md` give the opt-out line, which
  goes below the block and wins. `text=auto eol=lf` would avoid this but is not
  what the AC asks for.
- 2026-12-15: **Addition.** `harness-check.sh` prints a `warn:` line, never a
  violation, when `.git` exists and git cannot list the hooks (for example a
  clone owned by another user). Otherwise the check would be skipped in silence.
- 2026-12-15: **AC3**, scratch `ac3.sh`, `git check-attr text eol` over every
  tracked path of the consumer. DienChan: the file's own 984 bytes identical, 20
  paths with `-text` same before and after; the only paths that changed are 7
  under `.harness/` and 3 shipped scripts. JustMessenger: 195 bytes identical,
  5 pinned paths same.
- 2026-12-15: **AC4**, scratch `ac4.sh`, Git for Windows 2.47.1 and WSL Debian
  (bash 5.2.37). Control with the installer of `0fb7713`: 15 CRLF files, WSL
  stops with `set: pipefail: invalid option name`, exit 2. New installer: the
  gate on Windows first fails on the `100644` hook; after the command from the
  message it passes. In a Windows clone with `core.autocrlf=true`, hooks and
  shipped scripts are `w/lf` (39 other files have CRLF, so the setting was
  active), and WSL runs `validate.sh quick` there with exit 0. A clone made by
  Linux git with `core.autocrlf=true` gives the same.
- 2026-12-15: **AC7**, same script, commands extracted from `docs/ADOPTION.md`.
  On an old CRLF clone after `--update`, the refresh left no CRLF in pinned
  files and kept an uncommitted edit. The first draft of the text was wrong:
  `git status` lists every refreshed file until `git add`, because the size
  changed. Text corrected and rehearsed. A file committed with CRLF went from
  `i/crlf` to `i/lf`.
- 2026-12-15: **Mutations**, scratch `mutate.py`: exact pair, one match required,
  file reread and `git diff --numstat` not empty before the case runs. WSL Debian
  (mawk): 39/39 killed. The first run was 37/38: M18 (marker matched inside a
  longer line) survived, so the case got a stronger input; H02 died for the
  wrong reason and was rewritten. Git Bash, 7 rerun: 6 killed, M20 (CR strip in
  the marker search) survives because MSYS gawk drops CR itself (ledger
  `platform-masked-defect`).
- 2026-12-15: Not run: bash 3.2 and BSD tools (no such machine here). The new
  installer code avoids `mapfile`, associative arrays and `sed -i`.
- 2026-12-15: **Gate.** Git Bash with shellcheck: `=== validate:quick passed
  ===`, 60 cases, real 4m42s / user 1m28s / sys 5m45s, with other agents running.
  Control, a clone of `0fb7713` run later: 54 cases, real 2m41s / user 1m08s /
  sys 4m18s. The loads differ, but the six cases clearly add time. WSL Debian at
  `f68b08d`: 60 cases, 3.0s, `passed with 1 skipped check(s)` (no shellcheck
  there). Linux CI waits for the push.
- 2026-12-15: **Supervise** (separate agent, tip 172e564): all ACs confirmed on
  realistic input, gate green. It found edge cases that break an invariant, listed
  below. It agreed with the `warn:` line and with this repo's extra LF rules.
- 2026-12-16: **Fixes after supervise**, `382c1c3` and `3fba8f8`; each case red
  first on 172e564.
  - F1, a second run deleted project lines: blocks are refreshed in place, none
    is removed (D2). Case `install_gitattributes_merge`, input `messy`.
  - F2, write through a symlinked `.gitattributes`: warned and skipped in every
    mode, the rest of the install completes. Case `install_gitattributes_symlink`.
  - F3, binary hook changed by git: `text=auto` (D1). Binary hooks with CRLF bytes,
    pinned and not pinned, in case `install_survives_windows_commit`. The opt-out
    line stays documented, now for a text file that must keep CRLF.
  - F4, refresh command skipped non-ASCII names: `core.quotePath=false`. Run by
    scratch `ac4.sh` with `.harness/ghi chú tiếng Việt.md`: CRLF before, LF after.
    It also matched `.harness/quick` committed with CRLF under `text=auto`
    (`i/crlf` before, `i/lf` after `git add`).
  - F5 and F6: one backlog item, `proposed`, not fixed here.
- 2026-12-16: **Fuzz**, scratch `fuzz.py`: random markers, EOLs and content, five
  runs per input with two block versions (A A B B A), compared with an oracle
  written apart from the installer. WSL: 6000 inputs (2 seeds), 0 failed. Git
  Bash: 150 inputs, 0 failed. Control on the installer of 172e564, 600 inputs: 2
  changed a project line.
- 2026-12-16: **Mutations** on WSL: 46/46 killed (M19 retired, N01 to N08 new).
  Git Bash rerun of N01, N03, N04, N08: killed. `ac3.sh` and `ac4.sh` rerun with
  the new rule: same results as before.
- 2026-12-16: **Second supervise**, on the fixes only (`172e564..3dec852`): ready to
  land, no blocking finding. Two wording remarks applied in `docs/ADOPTION.md` and
  the TEST_MATRIX row.
- 2026-12-16: **Approved under delegation** by the main session (user's message of
  2026-12-15), not by the user directly. Rebased onto `fdfa316`; one conflict in
  `docs/HARNESS_BACKLOG.md`, both new items kept. in_progress → human_review →
  merging.
- 2026-12-16: Pushed `fdfa316..f8e847f`, Linux CI run 49698287630 green. merging →
  done.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
