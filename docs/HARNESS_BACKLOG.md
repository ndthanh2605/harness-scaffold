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

Story-ID Shape Is Defined in Six Places

### Discovered While

Garden sweep 04aa608..4093cca (Phase 16, US-082), 2026-12-25; filed by the
Phase 16 backfill fix pass as the promotion of the ledger row.

### Current Pain

The story-ID shape `[A-Za-z]+-[0-9]+` and the epic shape are written out by
hand in six shipped files. Widening one shape (US-082) meant touching four of
them, and the copies already disagree at the edges, so the next change to the
shape will miss one.

### Evidence

`docs/GARDEN_LEDGER.md` row `story-id-shape-duplicated` (count 6, `proposed`):
11 places in `scripts/harness-check.sh` (`STORY_ID_RE` and the same regex as an
awk literal in `ev_declared`), `scripts/list-packets.sh`, `scripts/new-story.sh`,
`scripts/story-worktree.sh`, `scripts/deviations.sh` and
`.harness/deviation-scan.example`. The copies differ: `scripts/deviations.sh`
accepts a lowercase epic (`[Ee][0-9]+-`) where every other reader takes only
`E`. `story_cite_re` in `scripts/harness-check.sh` stays `US-[0-9]+` on purpose
(it names this repository's own prefix for the shipped-file citation rule), but
nothing beside `STORY_ID_RE` says so. The comments in `harness-check.sh` and
`deviation-scan.example` point at `list-packets.sh` as the source while each
file keeps its own copy.

### Suggested Improvement

Structure first: `scripts/list-packets.sh` prints the ID (and epic) of each
packet it lists, so callers stop parsing file names; inside `harness-check.sh`
pass `STORY_ID_RE` to the awk with `-v`. Decide the epic case (`E` only, or
`[Ee]`) once. Say beside `STORY_ID_RE` why `story_cite_re` is US-only. If the
shared lister cannot serve `new-story.sh` and `story-worktree.sh`, add an L1
`tests/run.sh` case that greps every story-ID literal in `scripts/*.sh` and
`.harness/*.example` and fails unless it is the one shape.

### Risk

Normal (shipped gate scripts; no change to which packets count as stories).

### Status

proposed

## Missing Harness Capability

### Title

ev_declared Guesses a Normal Packet From the File Name

### Discovered While

Phase 16 backfill review of US-082, 2026-12-25 (nit 1).

### Current Pain

`ev_declared` in `scripts/harness-check.sh` decides whether a file is a normal
packet or a document of a high-risk bundle from its name: since US-082 any
`<letters>-<digits>` name counts as a packet. A bundle document named like
`phase-2.md` or `rollout-1.md` that holds a ```files block is then attributed
to itself instead of the bundle's `execplan.md`, so the bundle story's
evidence warning misses those declared files.

### Evidence

US-082 workpad, `## Backfill review (2026-12-25)`: the bundle test widened from
a name starting `US-<digits>` to any `<letters>-<digits>` name. The template
names (design, overview, validation, workpad) are unaffected, so no current
packet trips it; a consumer bundle with such a document name would.

### Suggested Improvement

Tell the awk which files are normal packets (pass the `normal_stories` list, or
a marker per file) instead of deciding from the file name; add a case with a
bundle document named `phase-2.md` that declares a file.

### Risk

Normal (shipped gate; warning only).

### Status

proposed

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

Push Gate Runs in WSL

### Discovered While

2026-12-26 over-harness review of the workflow, docs and backlog.

### Current Pain

The 2m00s target for `bash tests/run.sh` on Windows Git Bash took four phases
(10, 17, 19, 20; about 13 stories) and still stands at 226 s. The cost is Windows
process creation, and only people who develop this repository pay it: consumers
run `scripts/harness-check.sh` (1.4 s over 173 packets on Git Bash) plus their own
hook, not this suite. The human's team consumers run Linux.

### Evidence

`scripts/wsl-gate.sh` runs the same quick rung in WSL Debian in 22–23 s (US-068
workpad, real runs). Git Bash: 226 s after US-093 (Phase 20). Git Bash coverage
still matters for Windows-only defects (ledger `platform-masked-defect`,
promoted-L0), so it moves to phase close instead of going away.

### Suggested Improvement

Diff against `.claude/skills/harness-git-push/SKILL.md` (this repository's gate
step) and `docs/ROADMAP.md` (Resume Checklist): on a Windows machine with WSL, the
push gate is `bash scripts/wsl-gate.sh`; a full Git Bash `validate.sh quick` runs
once when a phase closes, and Linux CI stays. Nothing shipped changes for
consumers: `validate.sh` keeps its contract.

### Risk

L3, approved by the human 2026-12-26 (it replaces the 2026-12-25 decision to keep
2m00s on Git Bash). Normal lane once narrowed to this repository's own gate.

### Status

accepted (human, 2026-12-26)

## Missing Harness Capability

### Title

PR Mode for a Protected Main Branch

### Discovered While

2026-12-26 over-harness review, while weighing use on the human's private team
repositories.

### Current Pain

The workflow writes to the main branch twice per story: the packet is "committed
and pushed on the main branch first" (`docs/HARNESS.md` → `### State Machine`,
`harness-git-worktree`), and the story lands as a fast-forward push to
`origin/main` (`harness-git-push`: "No PR is created or required"). A repository
with branch protection (required reviews, required checks) refuses both pushes.
Pushing the packet to main first is also what keeps two people from taking the
same next story ID; with branches and PRs, `new-story.sh` can hand two people the
same `US-<n>`, and the `duplicate-story-id` check only fails after both merge.

### Evidence

No shipped file mentions a protected branch or a PR path (grep of the git skills,
`docs/HARNESS.md`, `docs/ADOPTION.md`, `scripts/story-worktree.sh`, 2026-12-26).
`harness-git-land`, the old PR-based skill, is deprecated and not in the install
manifest. The story-ID shape `[A-Za-z]+-[0-9]+` already accepts tracker keys such
as `PROJ-123`.

### Suggested Improvement

Diff against `docs/HARNESS.md` (State Machine), the `harness-git-worktree`,
`harness-git-push` and `harness-intake` skills, `scripts/new-story.sh` and
`scripts/story-worktree.sh`: a per-repository mode (fast-forward, today's
default, or PR). In PR mode the packet travels on the story branch,
`human_review` is the PR review, the `harness-supervise` report goes into the PR
body, and `merging → done` is the merge by the host. Story IDs come from the
team's tracker key (or a given ID) instead of the next local number. Start from
the deprecated `harness-git-land` instead of writing anew. Do the structure part
of "Story-ID Shape Is Defined in Six Places" first or in the same story, since
both touch how IDs are read.

### Risk

L3 (changes the feature workflow), approved by the human 2026-12-26. High-risk
lane at intake: it changes the shipped git workflow for every consumer.

### Status

accepted (human, 2026-12-26)

## Missing Harness Capability

### Title

Narrow Autonomous Lane

### Discovered While

2026-12-26 over-harness review; this is ROADMAP item 6c ("one narrow autonomous
lane"), parked until now.

### Current Pain

Every story stops at `human_review` for a human approval in chat, so agents and
bots cannot finish even a zero-risk change unattended. Orchestrator runs already
approve `human_review → merging` after a clean independent `harness-supervise`
pass, but only under a per-session go-ahead, not as a rule the harness states.

### Evidence

6c's entry conditions: the consumer driver cold start passed in 6a; the Phase 5
inner-loop precondition held on 2026-12-14 and needs a recheck over the last five
done stories before work starts. Orchestrated Phases 7 and 9–15 approved after a
clean supervise pass; the later backfill found two real defects, so a clean
supervise pass alone was not enough there (orchestrator notes, 2026-12-25).

### Suggested Improvement

Diff against `docs/FEATURE_INTAKE.md` (Lanes) and `docs/HARNESS.md` (State
Machine): an `auto` lane for work with 0 risk flags and no hard gate, the L1
`deviation-scan` enabled (Declared Files respected, no unmarked workaround),
`validate.sh quick` green and a clean independent `harness-supervise` pass. Then
the agent moves `human_review → merging` itself (PR mode: opens the PR and lets
the host merge it when required checks pass). Anything else stops at
`human_review`. No new skill. Decide in the packet what replaces the backfill
that caught the two defects (for example a gardener sweep over each auto range).

### Risk

L3 (relaxes human review for a lane), approved by the human 2026-12-26.
High-risk lane at intake. Blocked by "PR Mode for a Protected Main Branch" for
PR-mode repositories.

### Status

accepted (human, 2026-12-26)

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
