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

proposed. Kept open by the human in the 2026-12-26 over-harness review: do not
close it. It stays parked until the ledger shows `justification-comment` at count
3 or more.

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

accepted (2026-12-25 review), partly done: US-085 (Phase 17) cut the Git Bash quick rung from 450 s to 394 s with test-side templates and no proof dropped. The human kept 2m00s (2026-12-25). Phase 19 (US-087..US-090) cut process creations in the shipped scripts and the suite driver: 394 s to 269 s on Git Bash, no proof dropped. Phase 20 (US-091..US-093) took it to 226 s (2026-12-26, about 3.04M System handles leaked at the time, no reboot). Still over 2m00s. Left by Phase 20: `mk_git_shim` sends every git call through /bin/sh; a `mk_installed_repo VAR` form, a REPLY form of `file_url` and fewer git processes in `ev_commit` (US-093 workpad); harness-check evidence costs about 9 processes per story in review (merging them changes edge behaviour, US-093 workpad); a CLAUDE.md the installer creates gets mode 0600 minus umask, kept from the old mktemp copy (US-087 workpad). Superseded 2026-12-26 (human decision, L3): the 2m00s Git Bash target is dropped in favour of "Push Gate Runs in WSL" below; no more Git Bash speed stories. The leftovers above stay as notes, not as work.

## Missing Harness Capability

### Title

script-conventions.sh Still Misses Some Forms

### Discovered While

Phase 16 backfill review of US-083, 2026-12-25 (nits 4 and 5).

### Current Pain

`tests/script-conventions.sh` is the only check of the shell conventions in
`scripts/README.md`, and hand probes found forms it lets through and forms it
flags wrongly, so a shipped script can drift with a green rung or a clean line
can fail it.

### Evidence

US-083 workpad, `## Backfill review (2026-12-25)`, hand probes:

- Root `cd` rule not flagged: `cd -P -- "${0%/*}/.."`, `pushd "${0%/*}/.."`,
  `cd "${BASH_SOURCE[0]%/*}/.."` (no shipped script uses them today).
- bash 3.2 rule not flagged: `[ ! -v x ]`, `[[ -n a && -v b ]]`, and other
  bash 4 forms the list does not name: `read -t 0.5` (fractional timeout),
  `{01..10}` (zero-padded range), `${x:0:-1}` (negative length).
- bash 3.2 rule flagged though clean: `read -r line # see -i` (`-i` in a
  trailing comment) and `echo "read -r then -i flag"` (text in a string).

### Suggested Improvement

Allow options before `--` in the cd rule and add `pushd` and `BASH_SOURCE`
lookups; let the `-v` rule see `!` and `&&`/`||` before `-v`; strip trailing
comments (and, where cheap, quoted strings) before the `read` rule; add the
three missing bash 4 forms. One fixture line per form in
`case_script_conventions_more`.

### Risk

Tiny (repo-local checker; nothing ships).

### Status

proposed

## Missing Harness Capability

### Title

Story Templates Copy Boilerplate Into Every Packet

### Discovered While

2026-12-26 over-harness review.

### Current Pain

Each normal story costs about 140 packet lines and 100 workpad lines (US-079 to
US-093). Much of it is template text copied verbatim, which every agent reads
again per story, and the workpad mirrors sections the packet already holds.

### Evidence

Over the US-06x to US-09x packets: 247 of 258 `## Stop Conditions` lines and 100
of 133 `## Workpad` lines repeat in three or more packets (the Plan Deviation
Protocol and the workpad pointer, restated). The workpad template repeats
`## Acceptance Criteria` and `## Validation` from the packet. `harness-git-pull`
records the HEAD SHA in the workpad after every sync, which git already keeps.
`harness-check.sh` requires only `## Status` and `## Acceptance Criteria`, so
none of this is a gate.

### Suggested Improvement

Diff against `docs/templates/story.md`, `docs/templates/story.workpad.md` and
`harness-git-pull`: `## Stop Conditions` becomes one line ("Extra stop
conditions: none") linking the Plan Deviation Protocol; drop the `## Workpad`
pointer section; drop the workpad's AC and Validation mirrors; record a sync only
when a conflict was resolved. Align `CLAUDE.md` ("every task") with the intake
skill ("every non-trivial task"), so tiny work states one `Lane: tiny` line
instead of loading the whole skill.

### Risk

Normal (templates and skills; no gate changes).

### Status

proposed (recommended in the 2026-12-26 review)

## Missing Harness Capability

### Title

Docs Restate Script Behaviour, and the Rung Examples Break the Exit Contract

### Discovered While

2026-12-26 over-harness review; ledger rows `tool-features-restated` (3) and
`exit-contract-not-applied` (7).

### Current Pain

`docs/HARNESS.md`, read at the start of every task, lists every L0 check (about
40 lines) and the exit-code details (GNU `make` mapping, `make -n`) that
`scripts/README.md` and `.harness/README.md` also hold; the copies already
disagree. The unedited `.harness/<rung>.example` files exit 1 on "not
configured", where the contract says 2.

### Evidence

Ledger rows above: `docs/HARNESS.md:403` omits exit 2 for the doctor;
`.harness/{quick,integration,e2e,platform,release}.example` and seven states of
`.harness/deviation-scan.example` exit 1 when nothing was checked.

### Suggested Improvement

Diff against `docs/HARNESS.md`: keep each rule and link to `scripts/README.md`
(checks, doctor) and `.harness/README.md` (exit codes for hook authors) for the
detail. Diff against the `.harness/*.example` files: exit 2 on "not configured"
and on could-not-run states. No new rule or check.

### Risk

Normal (shipped docs and hook examples).

### Status

proposed (recommended in the 2026-12-26 review)

## Missing Harness Capability

### Title

Pin the Install Source

### Discovered While

2026-12-26 over-harness review, for private team repositories.

### Current Pain

`docs/ADOPTION.md` and the installer's help install with `curl … /main/… | bash`:
an unpinned branch of a public repository. A team repository needs a fixed
version, or an internal mirror.

### Evidence

`scripts/install-harness.sh` reads `HARNESS_SOURCE_BASE_URL` (default: the
`main` branch), and `--source` installs from a local checkout, so pinning needs
no code.

### Suggested Improvement

Diff against `docs/ADOPTION.md`: show a pinned form (a tag or commit in
`HARNESS_SOURCE_BASE_URL`, or `--source` from a vendored checkout) first, and the
`main` form as the moving option.

### Risk

Tiny (docs only).

### Status

proposed (recommended in the 2026-12-26 review)

## Missing Harness Capability

### Title

Commits Outside Declared Files Pass Without a Deviation

### Discovered While

Phase 21 backfill (independent supervise passes over US-094 to US-097 and a gardener sweep 4093cca..6ec8146), 2026-12-26.

### Current Pain

A commit that names a story in its subject can change files outside that story's Declared Files while the workpad reads `Deviations: None.`; only a later supervise pass notices.

### Evidence

Ledger row `correction-logged-as-note-not-deviation` reached count 4 (`proposed`): a984fcc changed `scripts/harness-doctor.sh` for US-096 and US-097 with no deviation (recorded and ratified afterwards in the backfill).

### Suggested Improvement

L1: a harness-check rule (or deviation-scan step) that compares the files of commits whose subject names a story ID with that story's Declared Files, exempting the workpad, the ledger and the close-out files, and fails unless a deviation entry names the crossing.

### Risk

Normal (shipped gate; new failure only for undeclared crossings).

### Status

accepted (human, 2026-12-26)

## Missing Harness Capability

### Title

Tracker Keys With Digits or Underscores Are Refused

### Discovered While

Phase 21 backfill (independent supervise passes over US-094 to US-097 and a gardener sweep 4093cca..6ec8146), 2026-12-26.

### Current Pain

PR mode says the story ID is the team's tracker key, but the one ID shape `[A-Za-z]+-[0-9]+` refuses common keys such as Jira `R2D2-45` or `MY_PROJ-1`.

### Evidence

US-096 backfill review; `lp_id_shape` in `scripts/list-packets.sh` (US-095).

### Suggested Improvement

Either widen the shape (for example `[A-Za-z][A-Za-z0-9_]*-[0-9]+`) in `lp_id_shape` and every checked copy, or state the limit in the PR-mode docs. Widening changes which packets count as stories.

### Risk

L3 (changes the story-ID invariant): needs the human's decision.

### Status

accepted (human, 2026-12-26: widen)

## Missing Harness Capability

### Title

Process-Cost Comments Restate the Scripts README Rule

### Discovered While

Phase 21 backfill (independent supervise passes over US-094 to US-097 and a gardener sweep 4093cca..6ec8146), 2026-12-26.

### Current Pain

About 20 per-site comments in shipped scripts restate the Git Bash process-cost rule that `scripts/README.md` already holds, and the `$(exec git ... 2>/dev/null)` idiom (50+ uses) has no stated rule.

### Evidence

Ledger row `process-cost-rule-in-comments` count 14 after the 4093cca..6ec8146 sweep; its L1 check catches `$(dirname` only.

### Suggested Improvement

Prune the per-site comments, add the idiom to `scripts/README.md`, optionally extend `tests/script-conventions.sh` to flag comments that restate the rule.

### Risk

Tiny to normal (comments and one convention check).

### Status

accepted (human, 2026-12-26)

## Missing Harness Capability

### Title

harness-doctor Opt-In Paths Are a Hand-Kept List

### Discovered While

Phase 21 backfill (independent supervise passes over US-094 to US-097 and a gardener sweep 4093cca..6ec8146), 2026-12-26.

### Current Pain

`scripts/harness-doctor.sh` skips opt-in paths a skill names from a hand-kept `case` list; each new opt-in file breaks every install until someone adds it.

### Evidence

Ledger row `doctor-optin-skip-hand-kept`: US-096 and US-097 missed it, 4 of 186 cases failed in the Phase 21 final pass (fixed in a984fcc).

### Suggested Improvement

Structure: skip any `.harness/<name>` that has no `.example` and no manifest entry, instead of listing names.

### Risk

Normal (shipped doctor; warning surface only).

### Status

accepted (human, 2026-12-26)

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
- Rung Hooks and Shipped Scripts Disagree on the Exit-2 Contract (implemented)
- Five Scripts Each Find Story Packets Their Own Way (implemented)
- Shipped-Script Conventions Live Only in Comments (implemented)
- Shipped Files Cite This Repository's Story IDs (implemented)
- Untested Fallback Paths and Messages After US-063 and US-072 (implemented)
- Committed CRLF Files Are Not Caught (implemented)
- Intake Gaps Left From the US-066 Cold Start (implemented)
- Epic Folders Outside `E[0-9][0-9]-*` Vanish Without a Warning (implemented)
- An Exported CDPATH Breaks the Root Lookup in Every Shipped Script (implemented)
- script-conventions.sh Misses Some Forms It Is Meant to Stop (implemented)
- harness-intake Leaves Some Fields Open on the Already-Done Path (implemented)
- Small Edges Left by the Phase 14–15 Backfill Review (implemented)
- harness-doctor Resolves a Relative `--source` From the Repository Root (implemented)
- Story-ID Shape Is Defined in Six Places (implemented)
- ev_declared Guesses a Normal Packet From the File Name (implemented)
- Push Gate Runs in WSL (implemented)
- PR Mode for a Protected Main Branch (implemented)
- Narrow Autonomous Lane (implemented)
