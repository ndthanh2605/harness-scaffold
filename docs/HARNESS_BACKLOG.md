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

Feature Map Template and Verification Artifacts as Evidence

### Discovered While

US-010 (harness-gardener). The talk describes a "Feature Map" (shared
user-facing vocabulary for every feature) plus a CLI, so agents can launch
the app and record screenshots or video of the changed flow as review
evidence. About 70% of the speaker's tokens go to verification.

### Current Pain

Story `## Evidence` and `TEST_MATRIX.md` accept text only. There is no
place for a run artifact (screenshot, recording, trace). There is also no
shared name list for UI features, so "the button in the left bar" is
ambiguous between human and agent.

### Evidence

Not observed here (harness-only repo, no UI). Proposed so the first
consumer with a UI has a slot ready. Promote when a story's review needs a
visual proof that text evidence could not carry.

Consumer evidence (2026-12-08, read-only survey of `F:\Projects\DienChan`, which runs an older harness install, 66 `done` stories):
the consumer built this unprompted. E07 US-004 created a feature map
(`scripts/android/features/`, a `README.md` index plus one file per
feature) so cheap workers can drive and verify the APK, and E07 US-007
attached before-measurements, mockups, and emulator proof as story
evidence. The entry condition holds. Derive the template from that layout
rather than inventing one.

### Suggested Improvement

Diff against `docs/templates/`: add `product/FEATURE_MAP.md` (feature id,
user-facing name, entry point, owning product doc). Diff against
`docs/templates/story.md` `## Evidence`: allow `artifacts/<US-ID>/<file>`
links. Diff against `.harness/e2e.example`: show writing screenshots into
that folder.

### Risk

Normal.

### Status

proposed

## Missing Harness Capability

### Title

Model / Property Validation Row (TLA+, Lean, Property-Based Testing)

### Discovered While

US-010 (harness-gardener). The talk uses TLA+ for multi-device sync state,
Lean for a virtualization library, and UI fuzzing for property-based tests.
With agents doing the heavy writing, these are now affordable.

### Current Pain

The story `## Validation` table has Unit / Integration / E2E / Platform /
Release only. A story whose risk is a state machine or concurrency has no
row that asks "is there a model or property proof?".

### Evidence

Not observed here. The installed pstack plugin already ships
`create-formal-verification-skill`, so tooling exists to route to.

Consumer evidence (2026-12-08, read-only survey of `F:\Projects\DienChan`, which runs an older harness install, 66 `done` stories):
E07 US-007 owns a state machine: the Android BACK-button layer stack
(`app/src/layers.js`). It took 5 review rounds of fixes (`aefa6a7`,
`2000a23`, `1584873`, `4cc8dea`, `9df7b03`), and the final proof,
`scripts/check-layers.mjs`, already uses holdouts and mutants, a
hand-rolled property test. The entry condition holds.

### Suggested Improvement

Diff against `docs/templates/story.md` and
`docs/templates/high-risk-story/validation.md`: add a `Model/Property` row
(optional, "— unless the story owns a state machine, protocol, or invariant
library"). Diff against
`.claude/skills/harness-intake/references/pstack-routing.md`: add a row
pointing at `pstack:create-formal-verification-skill`.

### Risk

Normal (adds an optional row; removes nothing).

### Status

proposed

## Missing Harness Capability

### Title

deviation-scan Does Not Scan Untracked Files for Markers

### Discovered While

US-011 `harness-supervise` rerun (finding 3; pre-existing at `51833d9`).

### Current Pain

Check 1 builds its file list from `git diff` only, so an untracked source
file is never scanned for workaround markers. It is reported only when it is
also undeclared; once declared, a `# FIXME` in it passes before it is
committed.

### Evidence

Supervise reproduction in a temp clone: untracked `src/d.py` containing
`# FIXME later` is reported only as `new source file not in ... Declared
Files`; declaring it clears every finding.

### Suggested Improvement

Diff against `.harness/deviation-scan.example`: add `git ls-files --others
--exclude-standard` to `changed`, and for an untracked file treat every line
as added (`sed 's/^/+/' "$f"`).

### Risk

Tiny (opt-in L1 hook; stricter, removes nothing).

### Status

proposed

## Missing Harness Capability

### Title

deviation-scan Fallback Base Assumes the Main Branch Is `main`

### Discovered While

2026-12-08 consumer survey of `F:\Projects\DienChan` (US-011 scan run in a
temp clone).

### Current Pain

When a workpad records no `HEAD: <sha>`, or on a `story/*` branch, the scan
falls back to `git merge-base HEAD origin/main`, then `main`. A consumer whose
main branch is `master` gets the wrong base. In DienChan, `origin/main` is a
stale branch that diverged on 2026-11-22, so the fallback diffs against an
old fork point and reports every file added since then.

### Evidence

DienChan: current branch `master`, `origin/main` last commit `edc2fb0`
(2026-11-22), 26 of 66 workpads record a `HEAD:` SHA. The other 40 would hit
the fallback. With a workpad SHA (E07 US-007, base `31a04d4`) the scan was
correct: no false positive over the story's real commits, and an injected
`// HACK` in an undeclared `app/x.js` gave both findings.

### Suggested Improvement

Diff against `.harness/deviation-scan.example`: resolve the default branch
from `git symbolic-ref refs/remotes/origin/HEAD`, then `main`, then `master`,
and print which ref became the base. Allow a `DEVIATION_MAIN=<ref>` override.

### Risk

Tiny to normal (opt-in L1 hook; changes the base only when no SHA is
recorded).

### Status

proposed

## Missing Harness Capability

### Title

Story IDs Are Unique Only Within an Epic

### Discovered While

2026-12-08 consumer survey of `F:\Projects\DienChan`.

### Current Pain

`scripts/new-story.sh` and the story README let each epic restart at
`US-001`. Anything that resolves a story by id alone then becomes
ambiguous: the US-011 scan on a `story/US-007-*` branch exits 1 with
"several packets carry id US-007".

### Evidence

DienChan reuses 14 ids across its 8 epics (`US-001` to `US-013`, `US-027`).
`US-007` alone names 4 packets (E02, E03, E05, E07). Not hit in practice
yet, because DienChan branches are named `e07-us002`, not `story/*`.

### Suggested Improvement

Pick one: (a) make the canonical id epic-qualified (`E07-US-007`) in the
branch convention and in `packet_id`, or (b) have the scan accept an
epic-qualified branch (`story/E07-US-007-*`) and match on epic + id.
(a) touches the story-naming contract, so it needs a human decision.

### Risk

Normal (naming contract).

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

Gardener Has No One-Shot Audit Mode

### Discovered While

2026-12-08 analysis of an external "make the codebase harder for agents to
break" audit prompt against `harness-gardener`.

### Current Pain

The gardener finds recurring weeds by pattern. It never measures feedback
loop speed, never mines `git log` for real failures, and never reviews
layers it has no regex for (tests, runtime, formal). A new consumer repo
gets no baseline. The 2026-12-08 audit had to be done by hand.

### Evidence

The 2026-12-08 audit found the items above from timings and `git log`.
None of them came from a marker scan, and none were in the ledger.

### Suggested Improvement

Add `audit` as a third mode in `.claude/skills/harness-gardener/SKILL.md`,
alongside `diff` and `sweep`. Read-only, report-only. Steps:
1. Time each configured `validate.sh` rung and record its output line count.
2. Mine `fix`/`revert` commits and high-churn files, and seed ledger rows
   with `impact` filled in (so they qualify for promotion at once).
3. Fill one table row per layer (shape, static, testing, formal, runtime,
   feedback, judgment), each with evidence or "Not warranted: <reason>".
4. Output 8–12 items, each with an effort and a verification command.
   Each item lands as a backlog entry.
Adoption: run it once after installing the harness into a consumer repo.

### Risk

Normal (skill change).

### Status

proposed

## Missing Harness Capability

### Title

Quick Gate Takes Over 90 Seconds on Git Bash

### Discovered While

2026-12-09 `harness-gardener` sweep `1f6d379...80f07b7` (follow-up to the
US-013 AC7 Note).

### Current Pain

`bash scripts/validate.sh quick` runs every commit and push. Since US-013
it takes about 1m40s on Windows Git Bash, so an agent runs it twice per
commit-and-push cycle and pays over three minutes. A gate that slow invites
skipping it, or calling `tests/run.sh` with `TESTS_ONLY` in its place.

### Evidence

US-013 workpad, AC7 Note: real 1m51s (user 38s, sys 2m04s) for 18 cases,
then 1m37s for 22 cases after D5. The slowest cases each take 18-22 s run
alone, and each `harness-check.sh` run takes ~8 s even on a fixture with no
story packets. Sys time dominates: the cost is process creation on Windows,
not the checks themselves. Rerun 2026-12-09 at `80f07b7`: about 1m40s.

### Suggested Improvement

Profile one `harness-check.sh` run and count the subprocesses it creates per
packet and per manifest entry. Fold per-line `grep`/`sed`/`awk` calls into a
single pass where possible. Share one fixture copy across the cases that only
read it. Keep every case: the goal is fewer process creations, not less proof
(US-013 AC7 forbids dropping cases).

### Risk

Normal (changes gate scripts and the regression suite; the mutation log
must still show every case killed).

### Status

proposed

## Missing Harness Capability

### Title

Story Template Still Describes the PR Gate

### Discovered While

2026-12-10, US-016 (`scripts/new-story.sh` scaffold).

### Current Pain

`docs/templates/story.md` (shipped) carries a state-machine comment that
says "PR linked", "human approves PR" and "PR merged". The PR gate was
retired; `docs/HARNESS.md` → `### State Machine` says no PR is required.
Every new story starts with stale text that the agent must hand-fix.

### Evidence

`docs/stories/US-016-shellcheck-quick-gate.md` as scaffolded at `4407b46`;
US-014 and US-016 both replaced the comment by hand.

### Suggested Improvement

In `docs/templates/story.md`, replace the comment with a pointer:
`<!-- State machine: see docs/HARNESS.md → ### State Machine (no PR gate). -->`.
Consider an L0 check in `harness-check.sh` for `PR` wording in templates.

### Risk

Tiny (shipped template text only).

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
