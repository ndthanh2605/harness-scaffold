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

Quick Gate Is Still Over 2m00s After the Shipped-Script Cuts

### Discovered While

US-063 A/B (AC7), 2026-12-25.

### Current Pain

`bash tests/run.sh` takes about 6m49s on the Windows Git Bash dev machine after
US-063, against the 2m00s target of US-027: 4m49s over. Every push pays it, and each
run leaks about 80k kernel handles until a reboot (the `multi-harness` session's
2026-12-25 measurement).

### Evidence

US-063 workpad `## A/B (AC7)`: two swapped rounds, branch 6m55.6s and 6m41.8s, sys
10m32s of 13m47s CPU, so process creation still bounds the run. The shipped scripts
now start 7,511 external commands per run (`## Profile after (AC6)`); the suite
itself started about 4k plus 4.5k forks in the US-054 profile. A Defender exclusion
for the suite's temp folder and the Git install showed no gain that could be told
apart from the handle-count drift between runs (at most small).

### Suggested Improvement

1. Test side: a pre-installed template for `mk_update_repos` and the scout install
   cases, so setup copies a folder instead of running the installer (step D of
   "Shipped Scripts Create Most of the Quick Gate's Processes", out of US-063's
   scope by the human's choice).
2. Profile again, then fewer or cheaper install and worktree cases where two cases
   prove the same thing, without dropping a proof (US-013 AC7).
3. Measure against 2m00s with the same A/B method; if it stays out of reach, ask the
   human whether the target changes (a removed validation requirement is a hard gate).

### Risk

Normal (test suite only for step 1; step 2 needs the human if any case goes).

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
- A New Script Can Go Unshipped Unnoticed (done)
- Python Scripts Use the Windows Code Page for Standard Streams (done)
- Installer Manifest Is Stale Relative to Skills (done)
- Blocked By Parser Known Gaps (done)
- Local and CI Shellcheck Versions Differ (implemented)
- CI Does Not Flag a Python Stream Case That Went n/a (implemented)
- A Pipe Under pipefail Reports the Writer's SIGPIPE (implemented)
- Evidence-Stale Warning Is Blind Under GIT_DIR (implemented)
- A Deviation-Scan Note Names No Target Status (implemented)
- Skills Do Not Say How to Run Without Subagents or Hooks (implemented)
- Intake Gaps Seen in the US-051 Cold Starts (implemented)
- A Hard Gate Does Not Say What "Narrowed Scope" Means (implemented)
- A Rung Opted Out With `skip` Is Never Asked Again (implemented)
- Checks Use One Exit Code for "Found Problems" and "Could Not Run" (implemented)
- A Top-Level Packet That Shares Its ID With an Epic Packet Cannot Be Started (implemented)
- No Doctor Command for a Broken or Stale Install (implemented)
- Story Worktree Script Edge Cases Left After US-034 (implemented)
- Task Loop Step 6 Questions Are Prose That Checks Could Answer (implemented)
