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

Supervise Does Not Compare the Diff With the Acceptance Criteria

### Discovered While

2026-12-22 review of the reference repositories (`README.md` → "Tracked
Versions"): `code-review` in mattpocock/skills at `6634aff`.

### Current Pain

`harness-supervise` checks declared files, deviations, reruns and evidence. No
step asks whether the diff does what the story asked. A criterion that is
missing, implemented wrongly, or joined by behavior nobody asked for is found
only if the reviewer happens to notice it.

### Evidence

Read from `.claude/skills/harness-supervise/SKILL.md` on 2026-12-22: the words
"acceptance criteria" do not occur in it. No shipped defect has been traced to
this gap yet.

### Suggested Improvement

`.claude/skills/harness-supervise/SKILL.md`: add a step that reads the diff
against the Product Contract and each criterion and reports three lists: missing
or partial, wrong, and not asked for. Quote the criterion for each finding.

### Risk

Normal: it adds a check and removes none.

### Status

proposed

## Missing Harness Capability

### Title

Intake Does Not Settle Open Decisions Before the Story Is Written

### Discovered While

The same review: `grilling` in mattpocock/skills at `6634aff`.

### Current Pain

`docs/FEATURE_INTAKE.md` asks for confirmation of an ambiguous direction only in
the high-risk lane. In the normal lane an agent can write a packet on a silent
assumption, and the human first sees it at review.

### Evidence

Read from `docs/FEATURE_INTAKE.md` and `harness-intake` on 2026-12-22. No rework
has been traced to it yet; before starting, look for one in the workpads.

### Suggested Improvement

`.claude/skills/harness-intake/SKILL.md` Step 4: before proposing a packet, list
the decisions still open. Look up facts instead of asking for them. Ask the human
only the decisions whose prerequisites are settled, in one numbered round, each
with a recommended answer; repeat until none is open. Skip it when none is.

### Risk

Normal. It becomes L3 if it changes a lane or a gate instead of adding questions.

### Status

proposed

## Missing Harness Capability

### Title

Skill Frontmatter Is Not Checked

### Discovered While

The same review: `scripts/check-frontmatter.mjs` in mattpocock/skills at `6634aff`.

### Current Pain

A `SKILL.md` with broken frontmatter, or without `name` or `description`, may not
load, and no gate says so here or in a consumer repository.

### Evidence

`scripts/harness-check.sh` contains no frontmatter rule (searched 2026-12-22).
Not observed here: all 12 skills open with a frontmatter block today.

### Suggested Improvement

`scripts/harness-check.sh`: fail when a `SKILL.md` has no closed frontmatter block,
or its `name` or `description` is missing or empty, or `name` differs from the
folder. Add a `tests/run.sh` case. Full YAML parsing would need a dependency, so
leave it out and say so.

### Risk

Tiny to normal: one check, no new file.

### Status

proposed

## Missing Harness Capability

### Title

A Story Cannot Say Which Stories Block It

### Discovered While

The same review: `to-tickets` in mattpocock/skills at `6634aff`.

### Current Pain

Each story has its own worktree, so several can run at once, but no packet field
says which must land first. The order lives in `docs/ROADMAP.md` prose or in the
chat.

### Evidence

`docs/templates/story.md` has no such field (read 2026-12-22). The backlog item for
the rest of the Scout group, on the US-042 branch, orders its three stories in
prose. No conflict caused by a wrong order has been recorded yet.

### Suggested Improvement

`docs/templates/story.md` and the high-risk `execplan.md`: an optional
`## Blocked By` section with story IDs. Optionally, `scripts/story-worktree.sh start`
refuses a story whose blockers are not `done`. Old packets without the section
stay valid.

### Risk

Normal.

### Status

proposed

## Missing Harness Capability

### Title

Evidence Rules Do Not Say Where Faked Data May Come From

### Discovered While

The same review: "Mock drift" in `tdd`, mattpocock/skills at `6634aff`.

### Current Pain

`docs/EVIDENCE.md` rejects tests with every dependency faked, but does not say
what a justified fake must be based on. A fake written from the author's own
reading passes against behavior that the real dependency may not have.

### Evidence

US-042, 2026-12-22: supervise rejected the story because its hook payloads were
hand-written and proved only that the script agreed with its author. Payloads from
real sessions replaced them. Recorded on that story's branch.

### Suggested Improvement

`docs/EVIDENCE.md`, rule 1: a faked response comes from a recorded real one, the
dependency's documentation or types, or a contract test. List every edit made to a
recorded one next to it.

### Risk

Tiny: one rule in one document.

### Status

proposed

## Missing Harness Capability

### Title

Rule Ablation Does Not Check That the Rule Was Read

### Discovered While

The same review: `/no-prose` and the Eval playbook in pstack `0.15.51`.

### Current Pain

`harness-gardener/references/ablation.md` scores the clones only. If an agent in the
`with` arm never opened the rule, or one in the `without` arm found it elsewhere,
the result says nothing about the rule, and nothing shows that this happened.

### Evidence

Read from `ablation.md` on 2026-12-22: it does not mention transcripts. Whether the
US-037 runs were affected is unknown.

### Suggested Improvement

`.claude/skills/harness-gardener/references/ablation.md` step 4: read from each
transcript which files were opened, and flag a rule that was not read or was read
in the wrong arm. Report the totals over all runs before leaving any out.

### Risk

Tiny: one reference file.

### Status

proposed

## Missing Harness Capability

### Title

Hook Exec-Bit Check Misses a Symlinked Hook and a Pre-Commit Run

### Discovered While

US-033 supervise, 2026-12-15 (findings F5 and F6).

### Current Pain

`scripts/harness-check.sh` fails a rung hook that git tracks without its exec
bit. In two rare setups it passes instead, without a warning, and the hook
still fails in a Linux checkout.

### Evidence

Both reproduced by the US-033 reviewer. F5: `.harness/quick` is a symlink to a
file tracked as `100644`; the check passes, because it reads the mode of the
link (`120000`) only, and `validate.sh` fails in the Linux clone. F6: the
harness is in a subfolder of a linked worktree, and `harness-check.sh` runs from
a pre-commit hook; git exports `GIT_DIR` there, so `git ls-files` finds no hook
and the check passes.

### Suggested Improvement

F5: for a hook tracked as `120000`, check the mode of the file it points to. F6:
find the hooks from the top of the worktree, or clear the exported `GIT_DIR`
without losing the index of the commit in progress. Add a case for each.

### Risk

Tiny to normal: one check, no new file.

### Status

proposed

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

proposed

## Missing Harness Capability

### Title

Two Story Packets Can Carry the Same ID

### Discovered While

US-043, 2026-12-23. Another session pushed `US-042-scout-enrich-hook` while this story,
then numbered US-042, was in `human_review`. It was renumbered before the merge.

### Current Pain

Branches, workpads, matrix rows, archive lines and commit subjects name a story by its
ID. Two packets with one ID mix those records, and nothing says so.

### Evidence

`scripts/harness-check.sh` at `0a8c09d` with both `US-042-*` packets in
`docs/stories/`: "43 story packet(s) validated, no violations".

### Suggested Improvement

`harness-check.sh` fails when two packets share an ID within the same scope (top level,
or one epic; "Story IDs Are Unique Only Within an Epic" set the scope), and
`new-story.sh` refuses an ID that a packet already uses.

### Risk

Normal: a new L0 rule; a consumer that already holds a duplicate goes red.

### Status

proposed

## Missing Harness Capability

### Title

Scout Enrichment Reaches No Consumer Repository

### Discovered While

US-042, which ported SWELSP's grep-enrichment hook to `scripts/scout-enrich.py`,
2026-12-22.

### Current Pain

The script works and is proven (`tests/run.sh` `scout_enrich_*`), but it is in no
install manifest, listed in no `scripts/README.md`, and registered in no
`.claude/settings.json`. A consumer repository that installs the harness does not
get it, and nothing tells anyone it exists. US-042's Product Contract was narrowed
to say so rather than imply otherwise.

### Evidence

`docs/GARDEN_LEDGER.md` → `manifest-list-in-prose` (count 4): the existing manifest
drift check only covers shipped skill directories, so a new file under `scripts/`
is caught by nothing. `scripts/scout-enrich.py` is the case that found it.

### Suggested Improvement

Three stories, in order:

1. `.claude/skills/harness-scout/SKILL.md` — the Explore-subagent dispatch
   contract, with a preamble that tells the subagent the enrichment exists so it
   can rely on enclosing-symbol context instead of re-reading whole files.
2. Installer integration: probe for `tree_sitter_language_pack` at install time,
   register the PostToolUse hook, add the script to the manifest and to
   `scripts/README.md`, and print a status line saying whether enrichment is
   active. The hook must register whether or not the dependency is present —
   the point of the runtime guard is that installing the pack later activates it
   with no reinstall.
3. `docs/ADOPTION.md` → "Optional: Scout Enrichment", including `SCOUT_ENRICH=off`.

Also worth doing with (2): extend the manifest drift check so every file in
`scripts/` must be in the manifest or on an explicit exclusion list, so the next
script cannot go unshipped unnoticed.

### Risk

Normal for (1) and (3). For (2), installer changes touch every consumer repository,
and registering a hook writes to a target's `.claude/settings.json` — that file may
hold the human's own hooks, so the merge must be as careful as the `CLAUDE.md`
managed-block merge already is.

### Status

proposed

## Missing Harness Capability

### Title

Scout Enrichment On Linux Is Unconfirmed

### Discovered While

US-042's second `harness-supervise` pass, 2026-12-23.

### Current Pain

`scripts/scout-enrich.py` is proven on Windows (Git Bash) only. The harness is
meant to work on Linux too, and `.github/workflows/quick.yml` runs the quick rung
on `ubuntu-latest`, but nothing there installs `tree-sitter-language-pack`, so
four of the five `scout_enrich_*` cases report `n/a` on the repo's only second
platform (`scout_enrich_degrades` needs Python but not the pack). The
human ruled on 2026-12-23 that the Linux proof is **deferred, not waived**: it is
confirmed when the harness is next installed on a Linux machine (US-042 workpad
D3).

### Evidence

`docs/GARDEN_LEDGER.md` → `skipped-gate-reads-green` (count 5). The deferral is
only safe because of the counter shipped with it: `scripts/validate.sh` now folds
`n/a:` lines into "passed with N skipped check(s)" (case
`validate_na_line_counted`), so a Linux run states out loud that the enrichment
cases did not run instead of reading green.

### Suggested Improvement

On the next Linux install: run `scripts/validate.sh quick`, confirm the
dependency-guarded cases report `n/a` and that the rung says so, then `pip
install tree-sitter-language-pack`, rerun, and confirm all five go `ok` with the
same pinned expectations (the per-language symbol paths are the part most likely
to differ, since they come from the grammars). Record the result in
`docs/TEST_MATRIX.md`, flipping the US-042 Platform column from `partial`. If a
grammar resolves differently on Linux, that is a finding about the pinned
expectations, not about the hook.

Decide then whether CI should install the pack. Doing so turns the four
dependency-guarded cases into real coverage on every push; not doing so leaves
`n/a` as the permanent CI state for them, which is honest but thin.

### Risk

Normal. No consumer repository is affected — the hook ships in none of them yet
(see "Scout Enrichment Reaches No Consumer Repository").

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
