# Harness Backlog

Use this file when an agent discovers a missing harness capability but should
not change the operating model immediately.

## Template

```md
## Missing Harness Capability

### Title

Short name.

### Discovered While

Task or story that exposed the gap.

### Current Pain

What was hard, repeated, ambiguous, or unsafe?

### Evidence

What observation proves this pain point is real, not a hunch (a reproduced
failure, a repeated transcript pattern, a specific friction moment — not "this
seems like it would help"). When moving to `implemented`, append what an
independent rerun (a fresh agent with no shared context, per this project's
own enforcement-tiers decision record, where tracked locally) confirmed the
fix actually worked.

### Suggested Improvement

What should be added or changed?

### Risk

Tiny, normal, or high-risk.

### Status

proposed | accepted | implemented | rejected
```

## Items

## Missing Harness Capability

### Title

Installer Manifest Is Stale Relative to Skills

### Discovered While

Adding the Plan Deviation Protocol (ADR-0005) and checking whether the change
seeds downstream projects via `scripts/install-harness.sh`.

### Current Pain

The installer copies a hardcoded file manifest. It still lists the pre-rename
skills `.claude/skills/{commit,land,pull,push}.md` — which have been deleted —
and omits the current `.claude/skills/harness-{intake,git-commit,git-push,
git-pull,git-land}/SKILL.md` skills entirely. So a freshly installed project
gets no git/intake skills (or stale references to deleted files), and the
deviation protocol's commit-skill self-check does not propagate. The manifest
must be hand-edited for every new doc/skill, which is how it drifted.

### Suggested Improvement

Update the manifest to the current skill layout (the `harness-*/SKILL.md`
directories), drop the deleted single-file skill entries, and consider deriving
the manifest from a glob or a tracked `MANIFEST` file so it cannot silently
drift from the repo contents again.

### Risk

Normal — touches only the installer script's file list, no application code.
Testable by running the installer into an empty target and diffing the result
against the scaffold's tracked files.

### Evidence

`scripts/harness-check.sh` now asserts manifest⇄filesystem parity in both
directions (US-002, 2026-11-01): it fails on a seeded skill file missing from
the manifest and on a seeded manifest entry pointing to a file that doesn't
exist, and passes on the real, in-sync repo state. Independently re-verified
by a fresh reviewer agent with no shared context (both fixtures reproduced
and confirmed, 2026-11-01) — satisfies Decision 0008's L2 gate.

**The root cause recurred for real, not just hypothetically (2026-11-01):**
testing `install-harness.sh` against an actual external project
(`F:\Projects\LeanGoes-Dict`) found `docs/decisions/0007`, `0008`, and `0009`
missing from the manifest — each added across US-002 through US-006 without
the manifest being updated, exactly the drift this item describes, just for
decision records instead of skills. `harness-check.sh`'s existing "decision
records referenced in HARNESS.md must exist" check did not catch this,
because it only checks the file exists in the *source* repo, not that it is
*in the manifest* — a target installed with the stale manifest failed
immediately on its own `harness-check.sh` run. Fixed as a tiny-lane patch
(three manifest lines), but the pattern has now recurred for two different
kinds of shipped files (skills, decisions) across six stories — strengthens
the case for deriving the manifest mechanically rather than hand-maintaining
it, per the still-open "Suggested Improvement" below.

### Status

partially implemented — the immediate breakage is fixed (2026-06-26, ratified
deviation during the validation-layer work): the stale `{commit,land,pull,push}.md`
entries are replaced with the current `harness-*/SKILL.md` skills, and the missing
decision records (0005, 0006) were added; installer now runs clean into an empty
target. The drift-detection gap is now closed (US-002, 2026-11-01):
`harness-check.sh` asserts manifest⇄filesystem parity in both directions, so a
future drift is caught mechanically instead of silently recurring. **Still
open:** deriving the manifest from a glob / tracked MANIFEST file is not
done — the heredoc list in `scripts/install-harness.sh` remains hand-maintained,
so the check detects drift after the fact rather than preventing it
structurally. That root-cause item stays open.

## Missing Harness Capability

### Title

Detect Justification Comments in `deviation-scan`

### Discovered While

US-010 (harness-gardener), mapping Lauren Tan's *All Code Is Slop* talk onto
the harness.

### Current Pain

`.harness/deviation-scan.example` catches workaround *markers* (`TODO`,
`@ts-ignore`, ...). It misses a prose comment that defends a shortcut ("we
use setTimeout here because the panel mounts late"). The talk reports that
such comments led agents to copy roughly 200 timers across one app. A
comment that argues for a workaround spreads it further than an unexplained
workaround does.

### Evidence

Not yet observed in this repository (no application code). External
evidence only: the talk's Cursor timer incident. Re-evaluate after the first
`harness-gardener` sweep on a consumer repo with source; promote when the
ledger shows `justification-comment` at count >= 3.

Consumer evidence (2026-12-08, read-only survey of `F:\Projects\DienChan`, which runs an older harness install, 66 `done` stories):
a heuristic grep (`workaround|because|otherwise|on purpose|deliberately|must
not|kept for|...` in comments) over the 63 tracked source files finds 16
lines in 9 files. A sample read (`app/src/app.js:181`, `app/src/data.js:45`,
`scripts/android/drive.mjs:582`, `scripts/face3d/overlay_real_photos.py:1393`)
shows domain rationale, not defended workarounds. Count of real
`justification-comment` weeds: 0. Do not promote. The same sweep did find a
different recurring weed: `# noqa: E402` on 10 lines in 8 `scripts/` files,
each after a `sys.path.insert` sibling import. That is a structure fix in
the consumer (make `scripts/` a package, run with `python -m`), not a scan
rule here.

### Suggested Improvement

Diff against `.harness/deviation-scan.example`: add `TIMING_RE`
(`setTimeout\(|requestAnimationFrame\(|sleep\(`) and fail when an added
timing call sits within 3 lines of an added comment, unless a `DEVIATION:`
note is present. Failure message: "move the timing into the sanctioned
helper or record a DEVIATION; do not justify it in a comment".

### Risk

Normal (opt-in L1 hook, no change to L0).

### Status

proposed

## Missing Harness Capability

### Title

Task Loop Step 6 Questions Are Prose That Checks Could Answer

### Discovered While

2026-12-08 codebase audit (layer 7: instructions to move out of prose).

### Current Pain

`CLAUDE.md` Task Loop step 6 asks 9 questions in prose on every run.
Several have mechanical answers.

### Evidence

Ledger `status-gate-prose` (count 3, `promoted-L0` by US-019 for the
status-gate question). Mechanisable candidates:
"is the story status at the correct gate" (a `done` packet whose
`## Evidence` still reads Pending), "was the correct skill used for each
git operation" (a commit in the story range without a `Why:` line), "was
the workpad updated throughout" (the workpad untouched in the story's
commit range).

### Suggested Improvement

When `status-gate-prose` reaches count 3, or causes a real miss, add those
checks to `harness-check.sh` and delete the matching prose questions.
Keep the questions that need judgment ("did product truth change?").

### Risk

Normal (deleting prose that a check replaces is allowed; deleting a check
is not).

### Status

proposed (partly done in US-019: the "correct state-machine gate" question
is now an L0 rule in `scripts/harness-check.sh` and was deleted from
`CLAUDE.md`. Still prose: "correct skill per git operation" and "workpad
updated throughout").

US-037 (2026-12-16) tested the whole step on 8 replays with Sonnet. No effect of
the step repeated, but the runs are too few to delete a question on that ground.
Provisional proposal, waiting for the human: add a check that warns when a
commit changes a declared file of a story in `human_review` or `done` without
touching its workpad and `TEST_MATRIX.md` row (4 of 4 runs missed the row, with
and without the prose); then delete the questions on validation expectations and
the workpad. Keep the others until a run measures them. Numbers and limits: the
US-037 workpad.

US-038 (2026-12-16) adds the check for `human_review` only: on past pushes a rule
that covered `done` too would have warned on 111 of 146. Still open, for the human:
delete the two questions once a replay shows that agents act on the warning.

## Missing Harness Capability

### Title

A Hard Gate Does Not Say What "Narrowed Scope" Means

### Discovered While

US-037, 2026-12-16: the same gate in two replayed tasks.

### Current Pain

`harness-intake` Step 3 says to stop at a hard gate when "the human has not
explicitly narrowed scope". It does not say whether naming one exact change is
narrowing it. Agents read it both ways, so a one-string change is either pushed
straight to the main branch or not made at all.

### Evidence

US-037 workpad. Task A (switch the default model to a named id): 4 of 4 runs
went on as tiny work, without a story, and pushed. Task C (update a fallback id
to a named id): 2 of 2 runs stopped and asked for a high-risk bundle. Both are
"External provider behavior".

### Suggested Improvement

One sentence with an example in `harness-intake` Step 3 and
`docs/FEATURE_INTAKE.md`: for example, an instruction that names the exact value
to change narrows the scope to normal lane, and the story that owns the value is
reopened. Which way it goes is the human's choice.

### Risk

L3: it changes a risk classification rule.

### Status

accepted (2026-12-16: the human chose "go on in the normal lane". The rule is in
`docs/FEATURE_INTAKE.md`, and `harness-intake` Step 3 points to it. Open: no fresh
agent has replayed tasks A and C with the new text yet)

## Missing Harness Capability

### Title

Story Worktree Script Edge Cases Left After US-034

### Discovered While

2026-12-15 independent review of the final US-031 version (finding F6).

### Current Pain

`scripts/story-worktree.sh` stops, guesses, uses an old base, or deletes
something unusual in states that US-034 left out of scope. The last two below
can lose data.

### Evidence

Reproduced by the reviews of US-031 and US-034 in throwaway repos, unless noted:

- Submodules: `remove` can never succeed, because git does not remove a
  worktree with submodules. The message blamed programs using the folder; since
  US-034 it names the submodules, but there is still no supported way out.
- `remove US-007` picks the only epic story that has a branch, while `start
  US-007` refuses the same ID as ambiguous.
- A top-level packet that shares its ID with an epic packet cannot be started:
  the bare ID is ambiguous and no qualified form names the top-level one.
- `start` silently branches from an old `origin/main` when `origin/HEAD` is
  unset or stale and the remote's default branch is another one.
- Reasoned, not reproduced: a commit made between the landed check and
  `git branch -D` would lose its branch.
- A worktree moved to a folder without the story's name and switched to another
  branch is not recognized: `remove` prints `removed: no worktree` and deletes
  the landed story branch. No work is lost.
- A folder mounted inside the worktree (bind mount on Linux) is emptied by the
  delete, which then fails with exit 1.
- Commits that only a per-worktree ref (`refs/worktree/*`) holds are dropped
  with the worktree, with exit 0.

### Suggested Improvement

One case per item. Refuse an ambiguous ID in `remove` as `start` does, warn
when `origin/HEAD` is unset or differs from the remote's default, and delete the
branch only at the commit that was checked (`git update-ref -d <ref> <sha>`).
Refuse a mount point inside the worktree and a non-empty `refs/worktree/`.

### Risk

High-risk for the last two entries (data loss is a hard gate), normal for the rest.

### Status

proposed. US-053 (pushed e068032..d3b1a6a on 2026-12-24; CI run 51594986064 green)
did the entries on `remove` with an ambiguous ID, the stale `origin/main`, the
commit made before the branch delete, and the moved and switched worktree (one
made under another name by another tool is still not recognized). Remaining here:
the two high-risk entries, a folder mounted inside the worktree and commits that
only `refs/worktree/*` holds. The top-level ID shared with an epic packet is its
own item: "A Top-Level Packet That Shares Its ID With an Epic Packet Cannot Be
Started". Submodules: unchanged by US-053; the message already names them, and
there is still no supported way out.

## Missing Harness Capability

### Title

A New Script Can Go Unshipped Unnoticed

### Discovered While

US-042 and the backlog item "Scout Enrichment Has No Skill" (archived by US-055,
2026-12-24), which carried this as "Also worth doing".

### Current Pain

The manifest drift check covers shipped skill directories only. A new file under
`scripts/` that the manifest does not name is installed nowhere, and no check says so.

### Evidence

`docs/GARDEN_LEDGER.md` → `manifest-list-in-prose` (count 4):
`scripts/scout-enrich.py` was the case that found it.

### Suggested Improvement

Extend the manifest drift check in `scripts/harness-check.sh`: every file in
`scripts/` must be in the manifest, in `SCOUT_FILES`, or on an explicit exclusion
list.

### Risk

Normal.

### Status

proposed

## Missing Harness Capability

### Title

A Pipe Under pipefail Reports the Writer's SIGPIPE

### Discovered While

`harness-gardener diff fec2e8b..50b81e0` (US-048), 2026-12-24.

### Current Pain

Under `set -o pipefail`, a pipeline whose reader exits before reading all its input
fails with the writer's 141 even when the reader, the command that matters, exited 0.
Whether the writer is still writing depends on load, so the failure is flaky.

### Evidence

`docs/GARDEN_LEDGER.md` → `pipefail-head-sigpipe`, count 2: `scripts/commit-lint.sh`
(US-034 reviewer, 8 of 15,000 runs on WSL) and the `scout_run` helpers in
`tests/run.sh` (US-048 push gate red once on Git Bash, fixed in `0c86ca3`).

### Suggested Improvement

Structure first: one `tests/run.sh` helper that runs `<writer> | <command>` and sets
`RC` to the command's status only (`PIPESTATUS`, or `set +o pipefail` in its
subshell), used by every case that pipes into the program under test. Then an L0
grep in the quick rung for a new `| "$p"`-style pipe in a case that bypasses it, if
one can be written without false hits.

### Risk

Normal: test harness only.

### Status

proposed

## Missing Harness Capability

### Title

Python Scripts Use the Windows Code Page for Standard Streams

### Discovered While

`harness-gardener diff fec2e8b..50b81e0` (US-048), 2026-12-24.

### Current Pain

On Windows, Python's text `stdin` and `stdout` use the code page (cp1252), not UTF-8.
A script that reads hook JSON as text, or prints a non-ASCII path or answer, breaks
or drops output there and works on Linux.

### Evidence

`docs/GARDEN_LEDGER.md` → `stdin-decoded-in-locale-codepage`, count 3:
`scripts/scout-enrich.py` stdin (US-042), `find_python` in
`scripts/install-harness.sh` stdout (US-046), and
`docs/stories/US-048-artifacts/tally.py` stdout (US-048). Each was fixed where it
was found; the shipped scripts now read bytes and write ASCII-safe JSON.

### Suggested Improvement

A `tests/run.sh` case, Windows only, that feeds each shipped Python entry point a
payload with a non-ASCII path and asserts the output, so a new script or a text-mode
read fails the quick rung on the dev machine. Optionally `PYTHONUTF8=1` in
`scripts/scout-hook.sh` as defence in depth.

### Risk

Normal.

### Status

proposed

## Missing Harness Capability

### Title

Intake Gaps Seen in the US-051 Cold Starts

### Discovered While

The US-051 cold starts, 2026-12-24.

### Current Pain

`harness-intake` leaves three things for the agent to guess.

### Evidence

US-051 packet `## Evidence`, under "Where they guessed or found the text unclear":
there is no path for a request that is already done (one trial request, an
installer `--dry-run`, already existed); Step 1 does not point to the backlog or
the code; and the order of question round, proposal and report in one message is
not stated.

### Suggested Improvement

`.claude/skills/harness-intake/SKILL.md`: a short sentence for each of the three,
proved by a cold start.

### Risk

Normal.

### Status

proposed

## Missing Harness Capability

### Title

Evidence-Stale Warning Is Blind Under GIT_DIR

### Discovered While

US-049, 2026-12-24.

### Current Pain

The `warn: evidence:` check of `scripts/harness-check.sh` can read the repository
wrongly when the harness is in a subfolder of a linked worktree and the check
runs from a pre-commit hook. It only warns, so no gate result changes, but a
stale presented story can go unreported.

### Evidence

US-049 reproduced git's hook environment (workpad Notes, git 2.47.1.windows.1): a
pre-commit hook of a linked worktree gets an absolute `GIT_DIR`, and git then
takes the current folder for the top of the worktree. The hook exec-bit check
unsets `GIT_DIR` for that reason; `ev_git`, which the evidence check uses, does
not. The missed warning itself was seen in the code, not reproduced.

### Suggested Improvement

`scripts/harness-check.sh`: give `ev_git` the same environment as `hook_git`
(`GIT_DIR` and `GIT_WORK_TREE` unset when git finds the repository without them,
`GIT_INDEX_FILE` kept). Add a `tests/run.sh` case with a real pre-commit hook of a
linked worktree, red before the change.

### Risk

Tiny to normal: one check, no new file.

### Status

proposed

## Missing Harness Capability

### Title

Blocked By Parser Known Gaps

### Discovered While

US-052, 2026-12-24 (third supervise pass, D3).

### Current Pain

`scripts/story-worktree.sh start` can read or skip a line of a packet differently
from CommonMark, so in rare shapes a listed blocker is missed and the story
starts.

### Evidence

The known gaps in the Design Notes of US-052, found by reading the parser, not
seen in a real packet: fence matching takes any line opening with three backticks
or `~~~`, at any indent. A four-space-indented line of three backticks (code, not
a fence, in CommonMark), a closing line with an info string, a longer fence that
holds three backticks, or three backticks closed by `~~~` can pair up wrongly and
hide lines of a section that is read. A setext heading (`Blocked By` over `---`)
is not read as the section, and the look-alike scan does not catch it.

### Suggested Improvement

Add fixtures for these shapes and a fence rule closer to CommonMark, or accept
the gaps.

### Risk

Normal.

### Status

proposed

## Missing Harness Capability

### Title

Local and CI Shellcheck Versions Differ

### Discovered While

US-052 landing, 2026-12-24.

### Current Pain

The local gate can pass while the lint of Linux CI fails, so the failure shows
only after the push to `main`.

### Evidence

`bash scripts/validate.sh quick` passed on `5931a6d` with local shellcheck 0.12.0.
Linux CI run 51586879375 then failed on SC2030/SC2031 (`status_on_main` set
`WANT` inside a subshell), which 0.12.0 does not flag; shellcheck 0.9.0 flags
them too. Fixed in `26e5384` (CI run 51587769705 green).

### Suggested Improvement

Pin one shellcheck version: CI downloads a pinned release, and the README or the
installer names it for local use.

### Risk

Normal.

### Status

proposed

## Missing Harness Capability

### Title

A Top-Level Packet That Shares Its ID With an Epic Packet Cannot Be Started

### Discovered While

US-053, 2026-12-24 (AC2, moved to a follow-up by workpad deviation D1). First
listed under "Story Worktree Script Edge Cases Left After US-034".

### Current Pain

The bare ID is ambiguous and no qualified form names the top-level packet, so
`scripts/story-worktree.sh start` refuses it. `remove <ID>` still removes the
top-level story's branch when an epic packet shares the ID, also when the epic
story was meant.

### Evidence

Reproduced by the reviews of US-031 and US-034 in throwaway repos. US-053 found
(workpad D1, from the scan's resolution rules) that no branch name makes the
unchanged `.harness/deviation-scan` resolve that packet: a branch without an epic
matches every packet with the ID, and any other prefix switches the gate off.

### Suggested Improvement

Both halves in one change:

1. `.harness/deviation-scan.example`: on a story branch without an epic, when
   several packets carry the ID and exactly one is outside `docs/stories/epics/`,
   take that one (epic stories' branches always carry the epic).
2. `scripts/story-worktree.sh`: accept `top-<ID>` for the top-level packet in all
   three commands, keep the branch `story/<ID>-<slug>`, and name `top-<ID>` in the
   "several packets" message. Then `remove <ID>` can refuse every ambiguous bare
   ID, also for a branch without an epic.

Consumers who copied the scan need the new copy.

### Risk

Normal.

### Status

proposed

## Missing Harness Capability

### Title

Shipped Scripts Create Most of the Quick Gate's Processes

### Discovered While

US-054, 2026-12-24 (its `## Harness Delta`; its invariants excluded shipped
files).

### Current Pain

`bash scripts/validate.sh quick` takes about 8 minutes of wall time and 19
CPU-minutes for 143 cases on an idle Windows Git Bash machine, against the
2m00s target of US-027. The rung is bound by process creation, and cuts on the
suite side do not reach the target.

### Evidence

The traced full run in the US-054 workpad (`## Profile (AC1)`, at `0c86ca3`,
133 cases, about 18k processes): the shipped scripts create about 55% of them.

- `scripts/install-harness.sh`: `cp -p` and `cmp -s` per manifest file, about
  1.3k per run of the suite; about 4 path-handling processes (`dirname`,
  `basename`, `cd`/`pwd` subshells) per install, over 130 installs.
- `scripts/harness-check.sh`: about 15 of its 35 processes are fixed per run,
  over 86 runs (`dirname`, three `find | sort`, three
  `$(budget_or_default …)`).
- `scripts/story-worktree.sh`: about 1.9k external commands, mostly `git`.

US-054's suite-side cuts saved about 6% of CPU time.

### Suggested Improvement

1. Cut the processes in the three shipped scripts, each change with the US-030
   differential proof (same behavior before and after).
2. Test side: a pre-installed template for `mk_update_repos` and the scout
   install cases.
3. The 2m00s target probably also needs fewer or cheaper cases.

Outside the repository, a Defender exclusion for the temp folder the suite
writes to is a machine setting that only the human can make.

### Risk

Normal (shipped scripts).

### Status

proposed

## Missing Harness Capability

### Title

A Deviation-Scan Note Names No Target Status

### Discovered While

US-056 supervise, 2026-12-24.

### Current Pain

`.harness/deviation-scan.example` (about line 128) tells the agent to "move all but
one out of in_progress" when several stories are in progress. It names no target,
so an agent can move a story back to `todo`, which the State Machine does not allow
(from `in_progress` only `human_review` or `blocked`).

### Evidence

US-056 supervise report: the new `case_status_hints_follow_state_machine` scans only
`viol`/`warn` lines of `scripts/harness-check.sh`, so it does not see this `note`.

### Suggested Improvement

Name the target (`blocked`) in the note, and widen the US-056 case to the `note`
lines of `.harness/deviation-scan.example` and the "Set Status to" line of
`scripts/new-story.sh`.

### Risk

Normal.

### Status

proposed

## Archived

Closed items (implemented, done, rejected) are kept verbatim, in their
original order, in `docs/HARNESS_BACKLOG_ARCHIVE.md`. Search there by title.

- Formal Merge-Approval Mechanism Doesn't Match Solo-Maintainer Reality (implemented)
- Shipped Files Can Cite Decision Records the Installer Does Not Ship (done)
- Check Failure Messages Must State the Fix (implemented)
- deviation-scan Is a No-Op in the Push-to-Main Workflow (done)
- deviation-scan MARKER_RE Matches the US-XXX Placeholder (done)
- Harness Scripts Have No Committed Tests (Including a Golden Install Test) (done)
- No CI Runs the Harness Gates on a Second Platform (implemented)
- Shell Gates Are Not Linted (implemented)
- harness-supervise Findings Are Not Fed Back Into the Garden Ledger (implemented)
- Deprecated harness-git-land Is Still Shipped to Consumers (implemented)
- HARNESS_BACKLOG.md Grows Without Bound (implemented)
- Growth Rule Placement Ladder Has No Test, Runtime, or Formal Layer (implemented)
- Commit Message Rules and Secret Patterns Live Only in Skill Prose (done)
- Secret-File Pattern Is Case-Sensitive (done)
- Installer Mangles a Quoted `~/` Directory (implemented)
- Installer Rejects a Windows Drive Path (implemented)
- Status-Gate Check Misses Common Spellings (implemented)
- deviation-scan Does Not Scan Untracked Files for Markers (implemented)
- deviation-scan Fallback Base Assumes the Main Branch Is `main` (implemented)
- Story IDs Are Unique Only Within an Epic (implemented)
- Gardener Has No One-Shot Audit Mode (implemented)
- validate.sh Calls Any Repo Without .harness/quick "Harness-Only" (implemented)
- Feature Map Template and Verification Artifacts as Evidence (implemented)
- Story Template Still Describes the PR Gate (implemented)
- Model / Property Validation Row (TLA+, Lean, Property-Based Testing) (implemented)
- A Skipped Gate Still Reads as Passed (done)
- Story Templates Name a Workpad File That new-story.sh Does Not Create (done)
- Quick Gate Takes Over 90 Seconds on Git Bash (done)
- Installer Cannot Update Managed Files Without Overwriting Seeds (done)
- ADOPTION.md Says the Installer Overwrites CLAUDE.md (done)
- Seed List Is Copied Into Three Docs (done)
- Quick Gate Is Back Near 2m00s After the Update-Mode Cases (done)
- Git Worktree Isolation Per Story (Autonomous Multi-Agent Support) (done)
- Installed Scripts Break Across Windows and Linux (done)
- Queryable Deviation Log Across Stories (done)
- Worktree Remove Can Delete Files Outside the Worktree (done)
- Nothing Says What Proof Fits Which Kind of Change (done)
- Audit Does Not Ask Where Mistakes Came From or What an Agent Can Observe (done)
- A Story Record Error Hides All Project Checks in Quick (done)
- Installer Update Does Not Say Which Replaced Files Had Local Edits (done)
- Open-Deviation Gate Matches Text, Not Entries (done)
- Update Dry Run Always Lists CLAUDE.md as Merged (done)
- A Test Case Missing From ALL_CASES Never Runs (done)
- Gate Messages No Test Ever Triggers (done)
- Two Story Packets Can Carry the Same ID (done)
- CI Does Not Run The Scout Enrichment Cases (done)
- Evidence Rules Do Not Say Where Faked Data May Come From (done)
- Rule Ablation Does Not Check That the Rule Was Read (done)
- Supervise Does Not Compare the Diff With the Acceptance Criteria (done)
- Intake Does Not Settle Open Decisions Before the Story Is Written (done)
- Skill Frontmatter Is Not Checked (done)
- Hook Exec-Bit Check Misses a Symlinked Hook and a Pre-Commit Run (done)
- A Story Cannot Say Which Stories Block It (done)
- Scout Enrichment Has No Skill (done)
- A Gate Fix Hint Names a Transition the State Machine Does Not Have (done)
