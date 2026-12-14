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

Git Worktree Isolation Per Story (Autonomous Multi-Agent Support)

### Discovered While

Symphony execution layer design session — evaluating what Symphony's orchestrator
provides that the harness git skills do not cover.

### Current Pain

The git skills (commit, push, pull, land) assume the agent is already on the
correct branch in the correct working directory. There is no skill or protocol
for creating an isolated workspace per story before work begins. This means:

- Two agents working simultaneously on different stories would trample each
  other's working tree.
- Agents have no standard way to create and clean up a per-story branch.
- The harness cannot support autonomous task pickup (agent selects a `todo`
  story and starts work) without first solving workspace isolation.

### Evidence

Consumer evidence (2026-12-08, read-only survey of `F:\Projects\DienChan`, which runs an older harness install, 66 `done` stories):
the maintainer already runs 6 story worktrees there through Orca
(`e03-us008`, `e07-us002`, ...). Parallel worktrees that merge back to the
main branch can leave two packets `in_progress` at once, and the US-011
`deviation-scan` then exits 1 by design. The worktree design must say which
story a worktree owns, so the scan does not have to guess from status.

In-repo incident (2026-12-08): two agent sessions shared this repository's
working tree. Push `5d151d3..ab1fcdd`, made by the session recording the
audit, also carried `f6a9d40` and `aacbd95` from the US-012 session, before
US-012 was reviewed (`docs/stories/US-012-check-unshipped-decision-citations.md:137`).
The human then accepted pushing other sessions' commits (US-014 records the
range instead of blocking). The structural fix for unreviewed work leaving
early is still one worktree per session.

### Suggested Improvement

Add a `worktree.md` skill to `.claude/skills/` that:

1. Creates a `git worktree` for the story (`git worktree add ../US-XXX story/US-XXX`).
2. Is called at the `todo → in_progress` state transition, before the `pull` skill.
3. Records the worktree path in the story workpad Environment stamp.
4. Tears down the worktree at `done` (`git worktree remove`).

Update the story template state machine to reference this skill at the
`todo → in_progress` gate. Update the `pull` skill to pull into the worktree
rather than the main workspace.

This enables agents to autonomously pick well-planned isolated stories, work
in parallel without conflict, and commit independently — each story gets its
own working tree from the moment an agent claims it.

### Risk

Normal — touches story state machine and two existing skills, but no
application code. Testable by running two agents against different stories.

### Precondition (added by US-010)

Do not accept this item until the single-agent inner loop is measurably
clean. Parallel agents multiply whatever the inner loop produces, weeds
included ("don't automate a bad loop", Lauren Tan, *All Code Is Slop*).
Proposed bar: across the last 5 done stories, no reverted commit, and
`harness-supervise` found no undeclared file or unratified deviation;
the latest `harness-gardener` sweep promoted no new weed.

### Status

proposed

## Missing Harness Capability

### Title

Mechanical Plan-Deviation Enforcement via `harness-cli`

### Discovered While

Adopting the Plan Deviation Protocol (ADR-0005) from chronicler. chronicler
enforced it with a `scripts/validate-plan.sh` bash gate; that artifact is wrong
for this lineage (no product code to scan here, and the mature sibling harness
enforces through a Rust `harness-cli` + durable layer, not grep scripts).

### Current Pain

**Partially addressed by ADR-0006.** The structural half now runs mechanically in
`scripts/harness-check.sh` (no `open` deviation on a done story; `## Declared Files`
fences parse), and a language-agnostic source-marker gate ships as
`.harness/deviation-scan.example`. What remains for this item is a **durable**
record: bash gates are diff/branch-scoped and project-opt-in, with no queryable
history of deviations across stories. A `harness-cli` durable surface would close
that gap.

### Suggested Improvement

Once the scaffold gains a `harness-cli` (as in `repository-harness`), add a
mechanical deviation gate modeled on that surface:

1. A durable deviation/intervention record (cf. `harness-cli intervention add`)
   so deviations live in the durable layer, not only in workpad prose.
2. A `story verify` check that fails when the workpad `## Deviations` has an
   `open` (unratified) entry, when an added source file is absent from the
   story's `## Declared Files`, or when a workaround marker was introduced
   without a logged, ratified deviation.
3. Wire that check into whatever validation gate the state machine enforces at
   `in_progress → human_review` (the equivalent of chronicler's `validate:quick`
   chaining), so "done via an undocumented workaround" no longer passes.

### Risk

Normal — adds CLI behavior and a state-machine gate, but no product/application
code. Testable with seeded story packets (positive: ratified deviation passes;
negative: open deviation / undeclared file / unannotated workaround fails).

### Status

proposed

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

## Missing Harness Capability

### Title

Quick Gate Is Back Near 2m00s After the Update-Mode Cases

### Discovered While

US-028 (installer update mode).

### Current Pain

US-027 brought `validate.sh quick` to 1m25s against a 2m00s target. US-028
added two install cases; the longest, `install_update_keeps_seeds`, takes
~31 s alone (three installer runs, one over `file://`). The rung now takes
about 1m51s, 9 s under the target.

### Evidence

2026-12-14, same machine, shellcheck on `PATH`: `83410d0` (before US-028)
real 1m35.6s, sys 3m19.7s; with US-028 real 1m50.7s and 1m53.3s, sys
3m55s and 3m46s. Starting the longest case first changed nothing, so the
cost is MSYS process creation across all 8 jobs, not one late tail.

### Suggested Improvement

The hot spots deferred from US-027: the `deviation_scan_*` cases (~19 s each,
run the shipped `.harness/deviation-scan.example`, so a fix helps consumers
too) and the installer (`install_*` cases, ~14 s per run). Same technique as
US-027: fewer forks, differential run, a mutation per rewritten rule.

### Risk

Normal (shipped scripts, behavior must stay identical).

### Status

proposed

## Missing Harness Capability

### Title

ADOPTION.md Says the Installer Overwrites CLAUDE.md

### Discovered While

US-028 (documenting `--update` in `docs/ADOPTION.md`).

### Current Pain

The brownfield conflict table says "`CLAUDE.md` exists | High — harness will
overwrite it | Back it up first". Since Decision 0007 the installer merges
`CLAUDE.md` by marker in every mode and never overwrites it; Step 2 also
describes `--override` as replacing protected files wholesale. A consumer
reading it takes needless manual steps.

### Evidence

`merge_claude_md()` in `scripts/install-harness.sh`; case
`install_merge_keeps_own_content` proves content outside the managed block
is kept.

### Suggested Improvement

Rewrite the conflict table and Steps 2–3 of Part 2 to match the installer.

### Risk

Tiny (docs only).

### Status

proposed

## Missing Harness Capability

### Title

Seed List Is Copied Into Three Docs

### Discovered While

`harness-gardener diff 485f0f6..ae6ad92` (US-028 story close).

### Current Pain

The manifest marks seeds by structure (`src:dst`), and `--update` keeps
exactly those. The six seed paths are also written out by hand in three
places: `scripts/install-harness.sh` `--help`, `docs/ADOPTION.md` "Upgrading
an Existing Install", and the `README.md` overlay diagram. Adding a seed means
three hand edits; a missed one tells consumers a file is kept, or replaced,
when it is not.

### Evidence

`docs/GARDEN_LEDGER.md` row `manifest-list-in-prose`, count 3 (three files,
one sweep), also raised by `harness-supervise` for US-028. All three copies
match the manifest at `ae6ad92`; this is promotion by Rule of Three, not by a
defect that shipped.

### Suggested Improvement

Structure first: keep the list only in `docs/ADOPTION.md`; `--help` and the
README diagram say "seeds (the `src:dst` manifest entries; see
docs/ADOPTION.md)". Then an L0 rule in `scripts/harness-check.sh`: every
seed target in the manifest heredoc appears in that ADOPTION.md list and the
list names no other path, with a `tests/run.sh` case.

### Risk

Normal (shipped check and installer help text).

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
