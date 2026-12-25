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

## Missing Harness Capability

### Title

Rung Hooks and Shipped Scripts Disagree on the Exit-2 Contract

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

US-069 and US-071 landed in parallel and left two rules for a missing tool: print `skip:` and exit 0, or exit 2. The `.harness/*.example` hooks exit 1 on "not configured" while `validate.sh` reports an absent hook with exit 2; `.harness/deviation-scan.example` exits 1 when nothing was scanned; `docs/HARNESS.md` leaves `harness-doctor.sh` out of the contract and lists `deviations.sh` under exit 1, which it never uses. A hook running GNU make, diff or grep exits 2 on real findings and is now reported as "could not run".

### Evidence

Gardener rows `missing-tool-contract-conflict` (3), `exit-contract-not-applied` (7); ledger `hook-tool-exit2-read-as-could-not-run`. Locations: scripts/validate.sh:29 vs :42, .harness/README.md:11-12 vs :40, docs/HARNESS.md:403-423.

### Suggested Improvement

Human decision first (L3): when a tool is missing, exit 2 or `skip:`? Suggested: exit 2 when the rung's only or required check cannot run, `skip:` for an optional check. Then state the rule once in HARNESS.md, align the examples and deviation-scan, tell hook authors to map a tool's exit 2 for findings to 1, and add a case that installs each unedited example as the hook and expects the documented code.

### Risk

Normal (changes the contract every hook relies on).

### Status

proposed — decided 2026-12-25 (human, L3): a missing tool means `skip:` (exit 0 with a `skip: <reason>` line), not exit 2. Exit 2 stays for a script or hook that cannot run at all for another reason (bad usage, cannot enter the repo). Story US-074.

## Missing Harness Capability

### Title

Five Scripts Each Find Story Packets Their Own Way

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

harness-check.sh, harness-doctor.sh, deviations.sh, deviation-scan.example and story-worktree.sh each list packets with their own globs (`E[0-9][0-9]-*` vs `E*`, symlinks skipped vs followed). A packet one script sees can be invisible to another.

### Evidence

Gardener row `packet-discovery-divergent` (5): harness-check.sh:31-60, harness-doctor.sh:106,140,145, deviations.sh:108, deviation-scan.example:55-66 (a comment claims it works "the way harness-check does", no case proves it), story-worktree.sh:179.

### Suggested Improvement

Add one fixture tree with the edge paths and a case asserting every script finds the same set. A shared sourced helper changes the shape of standalone shipped scripts: human decision (L3).

### Risk

Normal.

### Status

proposed — decided 2026-12-25 (human, L3): one shared shipped script lists story packets, and every other script uses it. Story US-075.

## Missing Harness Capability

### Title

Shipped-Script Conventions Live Only in Comments

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

"Each process is slow on Git Bash" is a comment copied into 7 files and is already broken (harness-doctor.sh forks `$(dirname "$0")` below that comment; validate.sh:53 forks on every gate). Four headers claim bash 3.2 support but no rung runs bash 3.2; US-063 made the installer need bash 4.2 and only a supervise review caught it.

### Evidence

Gardener rows `process-cost-rule-in-comments` (7), `bash32-claim-unchecked` (4).

### Suggested Improvement

An L1 grep in `.harness/quick`: fail on `$(dirname`/`$(basename` in `scripts/*.sh`, and on bash-4-only syntax (`declare -A`, `mapfile`, `${v,,}`, `printf '%(`, `&>>`, negative subscripts) in files that claim 3.2. Keep one line in scripts/README.md and delete the comment copies.

### Risk

Normal.

### Status

proposed

## Missing Harness Capability

### Title

Shipped Files Cite This Repository's Story IDs

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

Story IDs mean nothing in a consumer repo, yet shipped files cite them: harness-scout/SKILL.md:69,72, harness-check.sh:240-241,415, scripts/README.md:120, deviations.sh:5. Nothing stops a new one.

### Evidence

Gardener row `shipped-text-cites-story-id` (4); older text, outside the swept range.

### Suggested Improvement

An L0 rule in harness-check.sh that fails on `US-[0-9]{3}` in manifest files unless the ID is on an allowlist of example IDs (US-001, US-007, ...), then clean the four files.

### Risk

Tiny to normal.

### Status

proposed

## Missing Harness Capability

### Title

Untested Fallback Paths and Messages After US-063 and US-072

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

Fallback branches give the same output as the main path, so no case can tell them apart: the tar fallback in install-harness.sh `precopy_new_files`, the early return in `load_same_as_source`, the linked-epics branch in harness-check.sh:48-60. `harness-doctor.sh` is not in the message trace (`GATE_MESSAGES`), so its `die` lines are unchecked.

### Evidence

Gardener row `fallback-path-no-case` (2, tallied); supervise US-072. The branches were proved only by throwaway scenarios in the US-063 workpad.

### Suggested Improvement

One committed case per fallback branch; add `scripts/harness-doctor.sh:die|problem` to `GATE_MESSAGES` with UNTESTED entries where no case can reach a line.

### Risk

Tiny to normal.

### Status

proposed

## Missing Harness Capability

### Title

Committed CRLF Files Are Not Caught

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

A file edited with Python text-mode writes on Windows gets committed with CRLF; nothing fails because harness-check parses CRLF on purpose.

### Evidence

Ledger `crlf-committed-from-windows-edit` reached count 3 (US-029 twice, US-062 in bf18a28).

### Suggested Improvement

A quick-rung check that `git ls-files --eol` shows no `i/crlf` outside an allowlist, or a `.gitattributes` rule for `docs/**/*.md`.

### Risk

Tiny.

### Status

proposed

## Missing Harness Capability

### Title

Intake Gaps Left From the US-066 Cold Start

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

The US-066 already-done replay still had to guess: the Step 6 Intake Report has no form for the already-done path; it is unclear whether the already-done question counts as an open decision; with no proposal, nothing says what fills the "facts and proposal" slot.

### Evidence

`docs/stories/US-066-artifacts/results.md`; ledger `replay-followups-not-filed`. The fourth gap ("the `pull` skill") was fixed in the post-landing pass.

### Suggested Improvement

One or two sentences in harness-intake Step 6 for the already-done path, then one fresh-agent replay.

### Risk

Tiny.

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
- Shipped Scripts Create Most of the Quick Gate's Processes (implemented)
