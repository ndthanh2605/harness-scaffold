# US-034 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in
     overview.md, design.md, execplan.md and validation.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-034-worktree-remove-data-loss@fdfa316`

## Plan

- [x] 1. Reproduce; probe link kinds in scratch folders.
- [x] 2. One case per finding in `tests/run.sh` (red).
- [x] 3. `scripts/story-worktree.sh` (green); shellcheck clean.
- [x] 4. One mutation per new guard.
- [x] 5. Try to break it: link kinds, path names, check order; time it.
- [x] 6. Skill, `scripts/README.md`, TEST_MATRIX row, F6 backlog item.
- [x] 7. Full gate on Git Bash and WSL Debian.

## Acceptance Criteria

- [x] AC1 (F1) nothing outside the worktree is deleted through a link
- [x] AC2 (F2) a worktree inside the worktree is refused, by name
- [x] AC3 (F3) a story folder on another branch is refused
- [x] AC4 (F4) `start` refuses the main working tree
- [x] AC5 (F5) no success while the story's folder is left
- [x] AC6 ignored paths are named before they are deleted
- [x] AC7 nothing is unlinked before every check has passed
- [x] AC8 every new guard has a killed mutation

## Validation

- [x] `TESTS_ONLY="<story_worktree cases>" bash tests/run.sh` — AC1–AC7
- [x] `bash scripts/validate.sh quick` — full gate

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — `remove` needs powershell.exe on Windows  (status: ratified)
- Planned: the packet names no new dependency; its design relies on Git Bash
  `find -type l` to see junctions.
- Actual / proposed: on Git Bash, `remove` also runs `powershell.exe` once to
  list junctions, and refuses when that fails. Linux and macOS are unchanged.
- Crosses invariant: a dependency added to a script shipped to consumers.
- Why: Git Bash shows a junction whose target is a volume path
  (`\\?\Volume{...}\...`) as a plain folder, so `find` misses it and
  `git worktree remove` empties its target (probe in the Notes). `cmd dir /S`
  follows junctions and would not end in a cycle; `git clean -n` does not name
  them.
- Resolution: ratified by the main session on 2026-12-16, under the authority the
  user delegated on 2026-12-15, not by the user directly.

### D2 — Refusals beyond F1 to F5  (status: ratified)
- Planned: the refusals listed in `design.md`.
- Actual / proposed: `remove` also refuses an unfinished merge whose autostash
  holds uncommitted edits, a link in place of a tracked folder, a worktree
  folder that is itself a link, and a search that fails. A locked worktree, a
  worktree with submodules and an unreadable index were refused by git before;
  they are now refused first, with their own message. Added after supervise, at
  the main session's request: an unfinished rebase, `git am` or notes merge, and
  a git repository in a folder git does not ignore.
- Crosses invariant: the script's interface (new refusals, exit 1).
- Why: the first lost uncommitted work with exit 0, the second lost files
  outside the worktree; the others keep "nothing is unlinked before every check
  has passed".
- Resolution: ratified by the main session on 2026-12-16, under the authority the
  user delegated on 2026-12-15, not by the user directly.

### D3 — Nested worktrees are found on disk, not in git's list  (status: ratified)
- Planned: compare the paths of the other registered worktrees (`design.md` 2).
- Actual / proposed: search the folder for `.git` files that point into a
  `worktrees/` folder. A registered nested worktree whose folder is gone is not
  refused, as it has no files to lose.
- Crosses invariant: design step 2.
- Why: it also finds worktrees of other repositories, and needs no comparison
  of path spellings.
- Resolution: ratified by the main session on 2026-12-16, under the authority the
  user delegated on 2026-12-15, not by the user directly.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-15: Work approved under the user's delegation of 2026-12-15.
  `git fetch`: origin/main is the base, nothing to integrate. Result: clean.
  HEAD: fdfa316. `todo → in_progress`.
- 2026-12-15: Probes in scratch folders (git 2.47.1.windows.1). `git worktree
  remove` emptied the target of every junction, with exit 0. Two kinds are not
  in the packet: a junction to a volume path (`\\?\Volume{...}\...`) is a plain
  folder to Git Bash, so `find -type l` misses it; and a junction in place of a
  tracked folder with the same content is clean to `git status`. `cmd dir /S`
  follows junctions and `git clean -n` does not name them; PowerShell lists
  them without following (about 0.5 s).
- 2026-12-15: The eight first cases failed on the old script, each for its own
  finding: F1 and F2 lost the files, F3 and F5 printed `removed:`, F4 printed
  the main tree. They pass on the new one. A ninth case covers searches that
  fail halfway.
- 2026-12-15: Decision of the user, in chat, passed on by the main session:
  ignored files are named and then deleted, not refused.
- 2026-12-16: Probe for D1, two junctions side by side in an ignored folder:

  | Junction to | `[ -L ]` | `stat` | `find -type l` | PowerShell |
  | --- | --- | --- | --- | --- |
  | `C:\...\ext2` | yes | symbolic link | listed | listed |
  | `\\?\Volume{...}\...\ext` | no | directory | missing | listed |

  With `powershell.exe` off the `PATH`, `remove` exits 1 ("could not list the
  junctions ... so it is not safe to delete") and nothing is unlinked or
  deleted; `start` and `path` do not use it.
- 2026-12-16: Time of `remove` on Windows. 60,000 files in 8,000 folders: old
  script 18.0 s and 14.5 s, new 19.7, 13.6 and 16.6 s, so the delete itself
  dominates; the PowerShell search took 1.0 s of it and `find` 1.7 s. Small
  worktree: old 1.5 s, new 2.6 s. 3,000 junctions: 23 s.
- 2026-12-16: Mutations N1–N24, each confirmed to change the file: 24/24 killed.
  23 on Git Bash; N12 (a tracked symlink is kept) only on WSL, because git
  checks such a link out as a plain file here. Five cannot be killed on Linux
  (N8, N9, N11, N20, N23: junctions only).
- 2026-12-16: `path` still prints the main working tree when the story branch is
  checked out there. The packet names only `start`; not changed.
- 2026-12-16: Full gate at `5c3bdce`. Git Bash with shellcheck: 63 cases,
  `=== validate:quick passed ===`, 3m25s. WSL Debian: 62 cases passed, one not
  applicable (volume junction), `=== validate:quick passed with 1 skipped
  check(s) ===`, because shellcheck is not installed there.
- 2026-12-16: `harness-supervise` (fresh agent) on `0420966`: F1 to F5 confirmed
  with its own runs, no weakened check, all three deviations recommended. It
  found two losses with exit 0: edits in a rebase autostash (and the patches of
  a stopped `git am`), and the commits of a repository inside a tracked folder.
  Both reproduced, fixed, each with a case that failed first. Also fixed: three
  messages whose command did not work, and an unproven check (N35).
- 2026-12-16: State git keeps per worktree, probed behind a clean status.
  Refused, because work can sit there: merge autostash, `rebase-merge`,
  `rebase-apply` (rebase and am), `NOTES_MERGE_WORKTREE`. Not refused:
  cherry-pick, revert and `sequencer` (they stash nothing; edits show in the
  status) and bisect (a log only). Open: commits held only by `refs/worktree/*`
  are dropped; in the backlog item.
- 2026-12-16: OneDrive folders are reparse points without a LinkType. The old
  walk entered none of the 233 folders of a real OneDrive, the new one all, and
  ended (0.5 s, read only). Refusing would have blocked every repo in OneDrive.
  A junction below such a folder was not tried.
- 2026-12-16: Cost of naming nested repositories, 60,000 files in 4,000 packages
  on a busy machine: `0420966` 21.4 and 28.2 s, new 22.4 and 30.4 s; with 100
  nested repositories 22.2 s.
- 2026-12-16: A worktree moved to a folder without the story's name and switched
  to another branch is still not recognized (supervise 4): nothing in git ties
  it to the story. No work is lost; in the backlog item.
- 2026-12-16: Mutations on `24bc4ae`, N1–N35 and N26b, each confirmed to change
  the file: 36/36 killed, 35 on Git Bash and N12 on WSL. WSL kills 30; the rest
  (N8, N9, N11, N20, N23, N31) need junctions. The OneDrive walk has no case.
- 2026-12-16: Full gate at `ba9109e`. Git Bash with shellcheck: 64 cases,
  `=== validate:quick passed ===`. WSL: the first run failed in
  `commit_lint_length` with exit 141, the next six passed (63 cases, one not
  applicable, shellcheck skipped). Not from this story: `scripts/commit-lint.sh`
  is unchanged, and its `printf | head -n 1` under `pipefail` (lines 31 and 42)
  can die of SIGPIPE when `head` exits first. Not seen in 3,000 direct runs each
  of the base and of this branch. Not fixed here: the file is not declared.
- 2026-12-16: **Second supervise**, after the rebase onto `06fff9a` (tip `cfb4104`):
  ready to land, rebase lost nothing, one new non-blocking finding. A relative
  folder link made in WSL stopped the PowerShell walk, and the message named no
  link. Fixed by the main session: the walk now names a folder it cannot read.
  Case `story_worktree_remove_unreadable_junction` failed first (rc 1), then passed;
  two real WSL links were unlinked with rc 0 and the outside folder kept. This
  last fix was not supervised again.
- 2026-12-16: **Approved under delegation** by the main session (user's message of
  2026-12-15), not by the user directly. The user did decide in chat that ignored
  files are named and then deleted. in_progress → human_review → merging.
- 2026-12-16: Pushed `06fff9a..8893fe4`, Linux CI run 49704346802 green. merging →
  done.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
